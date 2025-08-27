-- METHOD 2: Z-Score Analysis
/*
- Want to exaine which instances' UMAU:Total Users looks highly suspicous based on a high z-score (e.g. more than 1 in 5 million chance that ratio would be observed naturally). Must meet the following critera:
   - Must have non-null values for both instance_user_count and umau_value (i.e. reporting both metrics)
   - Excluding from analysis small instances (less than 1000 total users) who have zero umau
   - Including in the analysis large instances (1000+ total Users) with zero umau. This will allow us to focus on true "zero" umau
*/


{% set user_threshold = 100 %}  --Analysis suggest is an appropriate size to use, as 157 instances are identified with zero UMAU but collectively contain 1.15MM total users. Could also look at user_threshold = 5000 (38 instances w/ 0.91MM users)

WITH base_data AS (
  SELECT 
    ping_created_date_month,
    dim_instance_id,
    host_name,
    CASE WHEN instance_user_count < umau_value THEN umau_value
         ELSE instance_user_count
         END AS corrected_user_count, -- in those rare instances that umau > instance_user_count, make instance_user_count = umau_value. othewise it would skew the data needed to compute the z-scores
    CASE WHEN umau_value < 0 THEN 0 ELSE umau_value END as umau,
    umau::FLOAT / corrected_user_count AS umau_ratio
  FROM {{ ref('mart_ping_instance') }} 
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

, stats AS (
  SELECT 
    ping_created_date_month,
    AVG(umau_ratio) as avg_ratio,
    STDDEV(umau_ratio) as stddev_ratio,
    AVG(LN(umau_ratio + 0.000001)) as avg_log_ratio, -- add a small constant because you can't take the LN of zero
    STDDEV(LN(umau_ratio + 0.000001)) as stddev_log_ratio -- add a small constant because you can't take the LN of zero
  FROM base_data
  GROUP by ping_created_date_month
)

, zscores AS (
  SELECT 
    b.*,
    LN(b.umau_ratio + 0.000001) as log_umau_ratio, -- add a small constant because you can't take the LN of zero
    s.avg_ratio,
    s.stddev_ratio,
    s.avg_log_ratio,
    s.stddev_log_ratio,
    -- Raw Z-score
    (b.umau_ratio - s.avg_ratio) / s.stddev_ratio as z_score_raw,
    -- Log-transformed Z-score
    (log_umau_ratio - s.avg_log_ratio) / s.stddev_log_ratio as z_score_log
  FROM base_data b
  LEFT JOIN stats s
     ON b.ping_created_date_month = s.ping_created_date_month
)
-- Flag instances with Z-score < -5 (extremely low ratios)
SELECT 
  ping_created_date_month,
  COUNT(*) as total_instances,
  COUNT(corrected_user_count) as total_users,
  COUNT(CASE WHEN z_score_raw < -5 THEN 1 END) as improbable_zscore_raw,
  --MIN(CASE WHEN z_score_raw < -5 THEN umau_ratio END) as min_improbable_zscore_raw,
  COUNT(CASE WHEN z_score_log < -5 THEN 1 END) as improbable_zscore_log,
  MIN(CASE WHEN z_score_log < -5 THEN umau_ratio END) as min_improbable_zscore_log,
  MAX(CASE WHEN z_score_log < -5 THEN umau_ratio END) as max_improbable_zscore_log,
  COUNT(CASE WHEN z_score_raw < -5 OR z_score_log < -5 THEN 1 END) as improbable_either_zscore,
  COUNT(DISTINCT CASE WHEN z_score_raw < -5 OR z_score_log < -5 THEN dim_instance_id END) as improbable_unique_instances,
  SUM(CASE WHEN z_score_raw < -5 OR z_score_log < -5 THEN corrected_user_count ELSE 0 END) as improbable_total_users,
  ROUND(SUM(CASE WHEN z_score_raw < -5 OR z_score_log < -5 THEN corrected_user_count ELSE 0 END)::FLOAT / SUM(corrected_user_count) * 100, 2) as pct_users_flagged
FROM zscores
WHERE corrected_user_count > 1000
GROUP BY ping_created_date_month
ORDER BY ping_created_date_month