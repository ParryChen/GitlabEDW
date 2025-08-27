-- METHOD 2: Z-Score Analysis
/*
- Want to exaine which instances' UMAU:Total Users looks highly suspicous based on a high z-score (e.g. more than 1 in 5 million chance that ratio would be observed naturally). Must meet the following critera:
   - Must have non-null values for both instance_user_count and umau_value (i.e. reporting both metrics)
   - Excluding from analysis small instances (less than 1000 total users) who have zero umau
   - Including in the analysis large instances (1000+ total Users) with zero umau. This will allow us to focus on true "zero" umau
*/


{% set user_threshold = 100 %}  --Analysis suggest is an appropriate size to use, as 157 instances are identified with zero UMAU but collectively contain 1.15MM total userping_statistics. Could also look at user_threshold = 5000 (38 instances w/ 0.91MM users)

{{ simple_cte([
    ('mart_ping_instance', 'mart_ping_instance')
]) }},

ping_instance_users AS (
  SELECT 
    ping_created_date_month,
    dim_instance_id,
    host_name,
    CASE WHEN instance_user_count < umau_value THEN umau_value
         ELSE instance_user_count
         END AS corrected_user_count, -- in those rare instances that umau > instance_user_count, make instance_user_count = umau_value. othewise it would skew the data needed to compute the z-scores
    CASE WHEN umau_value < 0 THEN 0 ELSE umau_value END as umau,
    umau::FLOAT / corrected_user_count AS umau_ratio
  FROM mart_ping_instance
  WHERE ping_deployment_type = 'Self-Managed'
    AND is_last_ping_of_month = TRUE
    AND is_internal = FALSE
    AND ping_product_tier = 'Free'
    AND corrected_user_count > 0
    AND umau IS NOT NULL
    --AND (umau > 0 -- Want to exlude small instances (< $USER_THRESHOLD) with zero UMUA because that drastically skews the data towards zero
    --   OR (umau = 0 AND corrected_user_count > $USER_THRESHOLD) -- But we want to include large instances (> $USER_THRESHOLD) with zero UMUA because those could be legitimate anomalies
    --   )
    --AND umau > 0
    AND (umau > 0 OR corrected_user_count > {{ user_threshold }})
    --AND umau > 0 AND corrected_user_count > $USER_THRESHOLD
    AND ping_created_date_month >= '2023-07-01'
)

, ping_statistics AS (
  SELECT 
    ping_created_date_month,
    AVG(umau_ratio) as avg_ratio,
    STDDEV(umau_ratio) as stddev_ratio,
    AVG(LN(umau_ratio + 0.000001)) as avg_log_ratio, -- add a small constant because you can't take the LN of zero
    STDDEV(LN(umau_ratio + 0.000001)) as stddev_log_ratio -- add a small constant because you can't take the LN of zero
  FROM ping_instance_users
  GROUP by ping_created_date_month
)

, z_scores AS (
  SELECT 
    ping_instance_users.*,
    LN(ping_instance_users.umau_ratio + 0.000001) as log_umau_ratio, -- add a small constant because you can't take the LN of zero
    ping_statistics.avg_ratio,
    ping_statistics.stddev_ratio,
    ping_statistics.avg_log_ratio,
    ping_statistics.stddev_log_ratio,
    -- Raw Z-score
    (ping_instance_users.umau_ratio - ping_statistics.avg_ratio) / ping_statistics.stddev_ratio as z_score_raw,
    -- Log-transformed Z-score
    (log_umau_ratio - ping_statistics.avg_log_ratio) / ping_statistics.stddev_log_ratio as z_score_log
  FROM ping_instance_users 
  LEFT JOIN ping_statistics 
     ON ping_instance_users.ping_created_date_month = ping_statistics.ping_created_date_month
)
-- Flag instances with Z-score < -5 (extremely low ratios)
SELECT 
  ping_created_date_month,
  dim_instance_id,
  host_name,
  corrected_user_count,
  umau,
  umau_ratio,
  log_umau_ratio,
  z_score_raw,
  z_score_log,
  -- Primary anomaly flag
  IFF(z_score_log < -5, TRUE, FALSE) AS is_improbable_zscore_log,
FROM z_scores
WHERE corrected_user_count > 1000  -- Focus on instances large enough to be concerning
ORDER BY z_score_log ASC, corrected_user_count DESC  -- Most anomalous first




