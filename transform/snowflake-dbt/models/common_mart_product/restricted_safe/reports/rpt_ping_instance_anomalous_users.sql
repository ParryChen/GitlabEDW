-- Enhanced METHOD 2: Z-Score Analysis with UMAU Growth Anomaly Detection
/*
Enhanced to include UMAU month-over-month growth anomaly detection:
- Detects instances where UMAU percentage increase has a z-score > 3 compared to population
- Uses logarithmic transformation for better statistical properties due to high skewness
- Includes existing UMAU ratio analysis and duplicate detection
- Focuses on instances with sufficient data quality for reliable analysis

Key additions:
- umau_mom_growth_analysis: Month-over-month UMAU growth calculation and z-score analysis
- is_anomalous_umau_growth_zscore: Boolean flag for z-score > 3 detection
- Both raw and log-transformed z-scores for different data distributions
*/

{% set corrected_user_count_threshold = 100 %}  
{% set umau_threshold = 100 %}

{{ simple_cte([
    ('mart_ping_instance', 'mart_ping_instance')
]) }},

-- Base data with month-over-month UMAU tracking
ping_instance_users_with_history AS (
  SELECT 
    ping_created_date_month,
    dim_ping_instance_id,
    dim_instance_id,
    host_name,
    dim_installation_id,
    ping_deployment_type,
    CASE WHEN instance_user_count < umau_value THEN umau_value
         ELSE instance_user_count
         END AS corrected_user_count,
    CASE WHEN umau_value < 0 THEN 0 ELSE umau_value END AS umau,
    -- Previous month UMAU for growth calculation
    LAG(CASE WHEN umau_value < 0 THEN 0 ELSE umau_value END) 
        OVER (PARTITION BY dim_instance_id ORDER BY ping_created_date_month) AS prev_umau,
    umau::FLOAT / corrected_user_count AS umau_ratio
  FROM mart_ping_instance
  WHERE is_internal = FALSE
    AND is_last_ping_of_month = TRUE
    AND umau_value IS NOT NULL
    AND (umau_value > {{ umau_threshold }} OR corrected_user_count > {{ corrected_user_count_threshold }})
),

-- UMAU Month-over-Month Growth Analysis
umau_mom_growth_analysis AS (
  SELECT 
    *,
    -- Calculate UMAU percentage growth
    CASE 
      WHEN prev_umau > 0 AND prev_umau IS NOT NULL 
        THEN ((umau - prev_umau) / prev_umau::FLOAT) * 100
      WHEN prev_umau = 0 AND umau > 0 
        THEN 1000.0  -- Cap extreme growth 
      ELSE 0
    END as umau_growth_pct,
    
    -- Log transformation for better statistical properties (adding small constant to handle zeros/negatives)
    LN(
      CASE 
        WHEN prev_umau > 0 AND prev_umau IS NOT NULL 
        THEN GREATEST(((umau - prev_umau) / prev_umau::FLOAT) * 100 + 1000, 0.001)  -- Shift to positive domain
        WHEN prev_umau = 0 AND umau > 0 
        THEN 2000.0  -- Log-safe extreme growth
        ELSE 1000.001  -- Log-safe zero growth (neutral point)
      END
    ) as log_umau_growth
  FROM ping_instance_users_with_history
  WHERE prev_umau IS NOT NULL  -- Only analyze instances with historical data
),

-- UMAU Growth Statistics by Month (Population Statistics)
umau_growth_statistics AS (
  SELECT 
    ping_created_date_month,
    -- Raw growth statistics
    AVG(umau_growth_pct) AS avg_umau_growth_pct,
    STDDEV(umau_growth_pct) AS stddev_umau_growth_pct,
    -- Log-transformed growth statistics (better for skewed distributions)
    AVG(log_umau_growth) AS avg_log_umau_growth,
    STDDEV(log_umau_growth) AS stddev_log_umau_growth,
    -- Additional statistics for reference
    PERCENTILE_CONT(0.50) WITHIN GROUP (ORDER BY umau_growth_pct) as median_umau_growth_pct,
    PERCENTILE_CONT(0.95) WITHIN GROUP (ORDER BY umau_growth_pct) as p95_umau_growth_pct,
    PERCENTILE_CONT(0.99) WITHIN GROUP (ORDER BY umau_growth_pct) as p99_umau_growth_pct,
    COUNT(*) as sample_size
  FROM umau_mom_growth_analysis
  GROUP BY ping_created_date_month
  HAVING COUNT(*) >= 50  -- Ensure sufficient sample size for reliable statistics
),

-- Enhanced ping instance data with UMAU growth z-scores
ping_instance_users AS (
  SELECT 
    umau_mom_growth_analysis.ping_created_date_month,
    umau_mom_growth_analysis.dim_ping_instance_id,
    umau_mom_growth_analysis.dim_instance_id,
    umau_mom_growth_analysis.host_name,
    umau_mom_growth_analysis.dim_installation_id,
    umau_mom_growth_analysis.ping_deployment_type,
    umau_mom_growth_analysis.corrected_user_count,
    umau_mom_growth_analysis.umau,
    umau_mom_growth_analysis.prev_umau,
    umau_mom_growth_analysis.umau_growth_pct,
    umau_mom_growth_analysis.log_umau_growth,
    umau_mom_growth_analysis.umau_ratio,
    umau_growth_statistics.avg_umau_growth_pct,
    umau_growth_statistics.stddev_umau_growth_pct,
    umau_growth_statistics.avg_log_umau_growth,
    umau_growth_statistics.stddev_log_umau_growth,
    -- Z-score calculations for UMAU growth
    CASE 
      WHEN umau_growth_statistics.stddev_umau_growth_pct > 0 
      THEN (umau_mom_growth_analysis.umau_growth_pct - umau_growth_statistics.avg_umau_growth_pct) / umau_growth_statistics.stddev_umau_growth_pct
      ELSE 0
    END as umau_growth_zscore_raw,
    CASE 
      WHEN umau_growth_statistics.stddev_log_umau_growth > 0 
      THEN (umau_mom_growth_analysis.log_umau_growth - umau_growth_statistics.avg_log_umau_growth) / umau_growth_statistics.stddev_log_umau_growth
      ELSE 0
    END as umau_growth_zscore_log
  FROM umau_mom_growth_analysis 
  LEFT JOIN umau_growth_statistics umau_growth_statistics 
    ON umau_mom_growth_analysis.ping_created_date_month = umau_growth_statistics.ping_created_date_month
),

-- Original ratio-based statistics (preserved from original query)
ping_statistics_umau_ratio AS (
  SELECT 
    ping_created_date_month,
    AVG(umau_ratio) AS avg_ratio,
    STDDEV(umau_ratio) AS stddev_ratio,
    AVG(LN(umau_ratio + 0.000001)) AS avg_log_ratio,
    STDDEV(LN(umau_ratio + 0.000001)) AS stddev_log_ratio
  FROM ping_instance_users
  GROUP BY ping_created_date_month
),

-- Combined z-scores (ratio + growth)
z_scores AS (
  SELECT 
    ping_instance_users.*,
    LN(ping_instance_users.umau_ratio + 0.000001) AS log_umau_ratio,
    ping_statistics_umau_ratio.avg_ratio,
    ping_statistics_umau_ratio.stddev_ratio,
    ping_statistics_umau_ratio.avg_log_ratio,
    ping_statistics_umau_ratio.stddev_log_ratio,
    -- Original ratio-based Z-scores
    (ping_instance_users.umau_ratio - ping_statistics_umau_ratio.avg_ratio) / ping_statistics_umau_ratio.stddev_ratio AS z_score_raw,
    (log_umau_ratio - ping_statistics_umau_ratio.avg_log_ratio) / ping_statistics_umau_ratio.stddev_log_ratio AS z_score_log
  FROM ping_instance_users 
  LEFT JOIN ping_statistics_umau_ratio 
     ON ping_instance_users.ping_created_date_month = ping_statistics_umau_ratio.ping_created_date_month
),

-- Duplicate detection Option 1: Same user count across installs
same_user_count_duplicates AS (
  SELECT 
    dim_instance_id, 
    ping_created_date_month
  FROM z_scores
  WHERE corrected_user_count > 10
  GROUP BY dim_instance_id, ping_created_date_month, corrected_user_count
  HAVING COUNT(dim_installation_id) > 1
),

-- Duplicate detection Option 2: Multiple installs in general
multi_install_duplicates AS (
  SELECT 
    dim_instance_id, 
    ping_created_date_month
  FROM z_scores
  GROUP BY dim_instance_id, ping_created_date_month
  HAVING COUNT(dim_installation_id) > 1
),

final AS (
  SELECT 
    z_scores.ping_created_date_month,
    z_scores.dim_instance_id,
    z_scores.dim_ping_instance_id,
    z_scores.dim_installation_id,
    z_scores.host_name,
    z_scores.corrected_user_count,
    z_scores.umau,
    z_scores.prev_umau,
    z_scores.umau_growth_pct,
    z_scores.umau_ratio,
    z_scores.log_umau_ratio,
    z_scores.z_score_raw,
    z_scores.z_score_log,
    -- NEW: UMAU growth z-scores
    z_scores.umau_growth_zscore_raw,
    z_scores.umau_growth_zscore_log,
    
    -- Enhanced anomaly flags
    IFF(z_scores.z_score_log < -5, TRUE, FALSE) AS is_improbable_zscore_umau_ratio_log,
    
    -- NEW: UMAU growth anomaly detection (using log z-score as recommended)
    IFF(ABS(z_scores.umau_growth_zscore_log) > 3, TRUE, FALSE) AS is_anomalous_umau_growth_zscore,
    
    -- NEW: Specific direction flags for UMAU growth anomalies
    IFF(z_scores.umau_growth_zscore_log > 3, TRUE, FALSE) AS is_extreme_umau_growth_spike,
    IFF(z_scores.umau_growth_zscore_log < -3, TRUE, FALSE) AS is_extreme_umau_growth_crash,
    
    -- NEW: Combined bot detection score (multiple signals)
    IFF(
      (z_scores.z_score_log < -5) OR 
      (ABS(z_scores.umau_growth_zscore_log) > 3) OR
      (z_scores.umau_growth_pct > 1000 AND z_scores.umau_ratio < 0.01),
      TRUE, FALSE
    ) AS is_high_confidence_anomaly,
    
    -- Original duplicate detection flags
    IFF(same_user_count_duplicates.dim_instance_id IS NOT NULL, TRUE, FALSE) AS is_likely_duplicate_same_large_user_count,
    IFF(multi_install_duplicates.dim_instance_id IS NOT NULL, TRUE, FALSE) AS is_likely_duplicate_multiple_installs,
    
    -- NEW: Additional context fields for analysis
    z_scores.avg_umau_growth_pct as monthly_population_avg_umau_growth,
    z_scores.stddev_umau_growth_pct as monthly_population_stddev_umau_growth
    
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
-- Optional: Focus on anomalous instances for analysis
-- WHERE is_high_confidence_anomaly = TRUE 
--    OR is_anomalous_umau_growth_zscore = TRUE
--    OR is_improbable_zscore_log = TRUE
ORDER BY ping_created_date_month DESC, 
         ABS(umau_growth_zscore_log) DESC,
         z_score_log ASC