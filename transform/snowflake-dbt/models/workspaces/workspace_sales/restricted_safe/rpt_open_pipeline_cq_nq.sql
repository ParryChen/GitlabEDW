SELECT
CASE WHEN days_in_stage <= 50 THEN '<= 50 days'
WHEN days_in_stage <= 90 THEN '51-90 days'
WHEN days_in_stage <= 180 THEN '91-180 days'
WHEN days_in_stage > 180 THEN '>= 180 days'
END                                                                                                   AS days_in_stage_bucket,
CASE
    WHEN days_in_stage <= 90 AND CURRENT_DATE() - sales_last_activity_date <= 30
        THEN 'Healthy Pipeline'
    WHEN days_in_stage > 90 AND CURRENT_DATE() - sales_last_activity_date > 30
        THEN 'Stale'
    WHEN days_in_stage > 90
        THEN 'Stalled'
END                                                                                                   AS pipeline_health_bucket,
report_role_level_1,
report_role_level_2,
report_role_level_3,
report_geo_pubsec_segment,
forecast_category_name,
sales_qualified_source_name,
CASE WHEN o.close_fiscal_quarter_date = c.current_first_day_of_fiscal_quarter THEN 'CQ' ELSE 'NQ' END AS quarter,
SUM(net_arr)                                                                                          AS open_pipeline
FROM prod.restricted_safe_common_mart_sales.mart_crm_opportunity AS o
LEFT JOIN common.dim_date AS c
ON o.close_date = c.date_actual
WHERE is_eligible_open_pipeline = TRUE
AND o.close_fiscal_quarter_date BETWEEN c.current_first_day_of_fiscal_quarter AND DATEADD(QUARTER, 1, c.current_first_day_of_fiscal_quarter)
GROUP BY ALL
