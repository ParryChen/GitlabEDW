WITH weekly_totals AS (
  SELECT
    opp.report_role_level_1,
    opp.report_role_level_2,
    opp.report_role_level_3,
    s.week_of_fiscal_quarter_normalised,
    s.current_week_of_fiscal_quarter_normalised,
    opp.close_fiscal_quarter_name,
    bucketing.bucket,
    DATEDIFF(QUARTER, s.current_first_day_of_fiscal_quarter, opp.close_fiscal_quarter_date) AS relative_quarter,
    SUM(bookings) AS total_created_closed
  FROM prod.restricted_safe_workspace_sales.rpt_forecast_bookings_bucketing as bucketing
  LEFT JOIN restricted_safe_common_mart_sales.mart_crm_opportunity AS opp
      ON bucketing.dim_crm_opportunity_id = opp.dim_crm_opportunity_id
  LEFT JOIN common.dim_date AS s
      ON opp.close_date = s.date_actual
  WHERE opp.arr_created_fiscal_quarter_date = opp.close_fiscal_quarter_date
      AND opp.created_fiscal_quarter_date = opp.close_fiscal_quarter_date
      AND opp.fpa_master_bookings_flag = TRUE
      AND
      (
          opp.close_fiscal_quarter_date <= s.current_first_day_of_fiscal_quarter
          AND
          opp.close_fiscal_quarter_date >= DATEADD(QUARTER, -5, s.current_first_day_of_fiscal_quarter)
      )
      AND COALESCE(opp.reason_for_loss, 'null')
      != 'Merged into another opportunity'
      AND (opp.order_type LIKE '%1%' OR opp.order_type LIKE '%2%' OR opp.order_type LIKE '%3%')
      AND opp.opportunity_category NOT LIKE '%Decom%'
      AND opp.opportunity_category != 'Internal Correction'
      AND opp.report_role_level_1 IN ('AMER', 'EMEA', 'PUBSEC', 'SMB', 'APJ')
      AND opp.close_date <= s.current_date_actual
      AND bucket IN ('Created and Closed','Pulled Forward')
  GROUP BY ALL
),
-- Get all unique dimensions
dimensions AS (
  SELECT DISTINCT
    report_role_level_1,
    report_role_level_2,
    report_role_level_3,
    close_fiscal_quarter_name,
    current_week_of_fiscal_quarter_normalised,
    bucket,
    relative_quarter
  FROM weekly_totals
),
-- Get all weeks that appear in the data
weeks AS (
  SELECT DISTINCT week_of_fiscal_quarter_normalised
  FROM weekly_totals
  WHERE week_of_fiscal_quarter_normalised IS NOT NULL
),
-- Create a complete grid of all dimensions x all weeks
dimension_week_grid AS (
  SELECT 
    d.report_role_level_1,
    d.report_role_level_2,
    d.report_role_level_3,
    d.close_fiscal_quarter_name,
    d.current_week_of_fiscal_quarter_normalised,
    d.bucket,
    d.relative_quarter,
    w.week_of_fiscal_quarter_normalised
  FROM dimensions d
  CROSS JOIN weeks w
),
-- Join back to get the actual data, filling missing weeks with 0
complete_data AS (
  SELECT 
    g.report_role_level_1,
    g.report_role_level_2,
    g.report_role_level_3,
    g.week_of_fiscal_quarter_normalised,
    g.current_week_of_fiscal_quarter_normalised,
    g.close_fiscal_quarter_name,
    g.bucket,
    g.relative_quarter,
    COALESCE(wt.total_created_closed, 0) AS total_created_closed
  FROM dimension_week_grid g
  LEFT JOIN weekly_totals wt
    ON g.report_role_level_1 = wt.report_role_level_1
    AND g.report_role_level_2 = wt.report_role_level_2
    AND g.report_role_level_3 = wt.report_role_level_3
    AND g.close_fiscal_quarter_name = wt.close_fiscal_quarter_name
    AND g.current_week_of_fiscal_quarter_normalised = wt.current_week_of_fiscal_quarter_normalised
    AND g.bucket = wt.bucket
    AND g.relative_quarter = wt.relative_quarter
    AND g.week_of_fiscal_quarter_normalised = wt.week_of_fiscal_quarter_normalised
)
SELECT 
  report_role_level_1,
  report_role_level_2,
  report_role_level_3,
  week_of_fiscal_quarter_normalised,
  current_week_of_fiscal_quarter_normalised,
  close_fiscal_quarter_name,
  bucket,
  relative_quarter,
  total_created_closed,
  SUM(total_created_closed) OVER (
    PARTITION BY 
      report_role_level_1,
      report_role_level_2,
      report_role_level_3,
      close_fiscal_quarter_name,
      current_week_of_fiscal_quarter_normalised,
      bucket,
      relative_quarter
    ORDER BY week_of_fiscal_quarter_normalised
    ROWS UNBOUNDED PRECEDING
  ) AS running_total_created_closed
FROM complete_data
ORDER BY 
  report_role_level_1,
  report_role_level_2,
  report_role_level_3,
  close_fiscal_quarter_name,
  current_week_of_fiscal_quarter_normalised,
  bucket,
  relative_quarter,
  week_of_fiscal_quarter_normalised