SELECT
snapshot_fiscal_quarter_name,
snapshot_date,
s.week_of_fiscal_quarter_normalised,
s.current_week_of_fiscal_quarter_normalised,
CASE WHEN days_in_stage <= 50 THEN '<= 50 days'
WHEN days_in_stage <= 90 THEN '51-90 days'
WHEN days_in_stage <= 180 THEN '91-180 days'
WHEN days_in_stage > 180 THEN '>= 180 days'
END                                                                                                              AS days_in_stage_bucket,
CASE
    WHEN days_in_stage > 90 AND snapshot_date - sales_last_activity_date > 30
        THEN 'Stale'
    WHEN days_in_stage > 90
        THEN 'Stalled'
    ELSE 'Healthy Pipeline'
END                                                                                                              AS pipeline_health_bucket,
report_role_level_1,
report_role_level_2,
report_role_level_3,
report_geo_pubsec_segment,
forecast_category_name,
CASE WHEN DATEDIFF(QUARTER, snapshot_fiscal_quarter_date, close_fiscal_quarter_date) = 0 THEN 'CQ' ELSE 'NQ' END AS cq_nq,
DATEDIFF(QUARTER, c.current_first_day_of_fiscal_quarter, o.snapshot_fiscal_quarter_date)                         AS relative_quarter,
MAX(CASE
            WHEN s.week_of_fiscal_quarter_normalised = s.current_week_of_fiscal_quarter_normalised
            THEN b.day_of_week - 1
        END) >= 3                                        AS current_week_snap_true,
SUM(net_arr)                                                                                                     AS open_pipeline
FROM restricted_safe_common_mart_sales.mart_crm_opportunity_daily_snapshot AS o
LEFT JOIN common.dim_date AS c
ON o.close_date = c.date_actual
LEFT JOIN common.dim_date AS s
ON o.snapshot_date = s.date_actual
LEFT JOIN common.dim_date AS b
ON s.current_date_actual = b.date_actual
WHERE is_eligible_open_pipeline = TRUE
AND snapshot_fiscal_quarter_date >= DATEADD(QUARTER, -4, c.current_first_day_of_fiscal_quarter)
AND DATEDIFF(QUARTER, snapshot_fiscal_quarter_date, close_fiscal_quarter_date) BETWEEN 0 AND 1
AND s.day_of_week = 3
GROUP BY ALL
