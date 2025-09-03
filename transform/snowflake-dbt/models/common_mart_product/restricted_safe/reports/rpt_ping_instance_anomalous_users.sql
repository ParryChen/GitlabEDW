-- METHOD 2: Z-Score Analysis
/*
- Want to exaine which instances' UMAU:Total Users looks highly suspicous based on a high z-score (e.g. more than 1 in 5 million chance that ratio would be observed naturally). Must meet the following critera:
   - Must have non-null values for both instance_user_count and umau_value (i.e. reporting both metrics)
   - Excluding from analysis small instances (less than 100 total users) who have zero umau
   - Including in the analysis large instances (100+ total Users) with zero umau. This will allow us to focus on true "zero" umau
*/


{% set corrected_user_count_threshold = 100 %}  --Analysis suggest is an appropriate size to use, as 157 instances are identified with zero UMAU but collectively contain 1.15MM total userping_statistics. Could also look at user_threshold = 5000 (38 instances w/ 0.91MM users)
{% set umau_threshold = 100 %}


{{ simple_cte([
    ('mart_ping_instance', 'mart_ping_instance')
]) }},

ping_instance_users AS (
  SELECT 
    ping_created_date_month,
    dim_ping_instance_id,
    dim_instance_id,
    host_name,
    dim_installation_id,
    ping_deployment_type,
    CASE WHEN instance_user_count < umau_value THEN umau_value
         ELSE instance_user_count
         END AS corrected_user_count, -- in those rare instances that umau > instance_user_count, make instance_user_count = umau_value. othewise it would skew the data needed to compute the z-scores
    CASE WHEN umau_value < 0 THEN 0 ELSE umau_value END AS umau,
    umau::FLOAT / corrected_user_count AS umau_ratio
  FROM mart_ping_instance
  WHERE is_internal = FALSE
    AND is_last_ping_of_month = TRUE
    AND umau IS NOT NULL
    AND (umau > {{ umau_threshold }} OR corrected_user_count > {{ corrected_user_count_threshold }})
)

, ping_statistics AS (
  SELECT 
    ping_created_date_month,
    AVG(umau_ratio) AS avg_ratio,
    STDDEV(umau_ratio) AS stddev_ratio,
    AVG(LN(umau_ratio + 0.000001)) AS avg_log_ratio, -- add a small constant because you can't take the LN of zero
    STDDEV(LN(umau_ratio + 0.000001)) AS stddev_log_ratio -- add a small constant because you can't take the LN of zero
  FROM ping_instance_users
  GROUP by ping_created_date_month
)

, z_scores AS (
  SELECT 
    ping_instance_users.*,
    LN(ping_instance_users.umau_ratio + 0.000001) AS log_umau_ratio, -- add a small constant because you can't take the LN of zero
    ping_statistics.avg_ratio,
    ping_statistics.stddev_ratio,
    ping_statistics.avg_log_ratio,
    ping_statistics.stddev_log_ratio,
    -- Raw Z-score
    (ping_instance_users.umau_ratio - ping_statistics.avg_ratio) / ping_statistics.stddev_ratio AS z_score_raw,
    -- Log-transformed Z-score
    (log_umau_ratio - ping_statistics.avg_log_ratio) / ping_statistics.stddev_log_ratio AS z_score_log
  FROM ping_instance_users 
  LEFT JOIN ping_statistics 
     ON ping_instance_users.ping_created_date_month = ping_statistics.ping_created_date_month
)

-- Duplicate detection Option 1: Same user count across installs (>= 2 installs with same corrected_user_count)
, same_user_count_duplicates AS (
  SELECT 
    dim_instance_id, 
    ping_created_date_month
  FROM ping_instance_users
  WHERE corrected_user_count > 10
  GROUP BY dim_instance_id, ping_created_date_month, corrected_user_count -- note we also group by corrected_user_count 
  HAVING COUNT(dim_installation_id) > 1
)

-- Duplicate detection Option 2: Multiple installs in general
, multi_install_duplicates AS (
  SELECT 
    dim_instance_id, 
    ping_created_date_month
  FROM ping_instance_users
  GROUP BY dim_instance_id, ping_created_date_month
  HAVING COUNT(dim_installation_id) > 1
)

, final AS (
  -- Flag instances with Z-score < -5 (extremely low ratios)
  SELECT 
    z_scores.ping_created_date_month,
    z_scores.dim_instance_id,
    z_scores.dim_ping_instance_id,
    z_scores.dim_installation_id,
    z_scores.host_name,
    z_scores.corrected_user_count,
    z_scores.umau,
    z_scores.umau_ratio,
    z_scores.log_umau_ratio,
    z_scores.z_score_raw,
    z_scores.z_score_log,
    -- Anomaly flags
    IFF(z_scores.z_score_log < -5, TRUE, FALSE) AS is_improbable_zscore_log,
    IFF(same_user_count_duplicates.dim_instance_id IS NOT NULL, TRUE, FALSE) AS is_likely_duplicate_same_large_user_count,
    IFF(multi_install_duplicates.dim_instance_id IS NOT NULL, TRUE, FALSE)  AS is_likely_duplicate_multiple_installs
  FROM z_scores
  LEFT JOIN same_user_count_duplicates
    ON z_scores.dim_instance_id = same_user_count_duplicates.dim_instance_id
   AND z_scores.ping_created_date_month = same_user_count_duplicates.ping_created_date_month
  LEFT JOIN multi_install_duplicates
    ON z_scores.dim_instance_id = multi_install_duplicates.dim_instance_id
   AND z_scores.ping_created_date_month = multi_install_duplicates.ping_created_date_month
)
SELECT * 
FROM final





