{{ simple_cte([
    ('dim_date', 'dim_date'),
    ('mart_crm_opportunity_daily_snapshot', 'mart_crm_opportunity_daily_snapshot'),
    ('mart_crm_opportunity', 'mart_crm_opportunity')
]) }},

starting_pipe_current_q AS (

    SELECT
      opportunity.dim_crm_opportunity_id,
      opportunity.close_fiscal_quarter_date,
      opportunity.close_fiscal_quarter_name,
      opportunity.net_arr                                                                                      AS open_pipe,
      opportunity.report_role_level_1,
      opportunity.report_role_level_2,
      opportunity.report_role_level_3,
      opportunity.report_geo_pubsec_segment,
      opportunity.forecast_category_name,
      DATEDIFF('quarter', opportunity.close_fiscal_quarter_date, dim_date.current_first_day_of_fiscal_quarter) AS relative_quarter
    FROM mart_crm_opportunity_daily_snapshot AS opportunity
    LEFT JOIN dim_date
        ON snap.snapshot_date = dim_date.date_actual
    WHERE
      dim_date.is_third_business_day_of_fiscal_quarter = TRUE
      AND opportunity.is_eligible_open_pipeline
      AND
      (opportunity.close_fiscal_quarter_date <= dim_date.current_first_day_of_fiscal_quarter
        AND opportunity.close_fiscal_quarter_date >= DATEADD('quarter', -5, dim_date.current_first_day_of_fiscal_quarter))
      AND opportunity.snapshot_fiscal_quarter_date = opportunity.close_fiscal_quarter_date
),

summary_starting AS (

    SELECT
      close_fiscal_quarter_date,
      close_fiscal_quarter_name,
      report_role_level_1,
      report_role_level_2,
      report_role_level_3,
      report_geo_pubsec_segment,
      forecast_category_name,
      relative_quarter,
      SUM(open_pipe)                                          AS open_pipe
    FROM starting_pipe_current_q
    GROUP BY ALL

),

-- Create date spine with current_day_of_fiscal_quarter_normalised
date_spine AS (

    SELECT
      dim_date.week_of_fiscal_quarter_normalised,
      MAX(dim_date.current_week_of_fiscal_quarter_normalised) AS current_week_of_fiscal_quarter_normalised,
      MAX(
          CASE
            WHEN dim_date.week_of_fiscal_quarter_normalised = dim_date.current_week_of_fiscal_quarter_normalised
            THEN dim_date_current.day_of_week - 1
          END
      ) >= 3                                                  AS current_week_snap_true
    FROM dim_date
    LEFT JOIN dim_date AS dim_date_current
    ON dim_date.current_date_actual = dim_date_current.date_actual
    WHERE dim_date_current.day_of_fiscal_quarter_normalised BETWEEN 1 AND 90
    GROUP BY ALL

),

-- Cross join to create full spine with all dimension combinations and all days
full_spine AS (

    SELECT
      date_spine.week_of_fiscal_quarter_normalised,
      date_spine.current_week_of_fiscal_quarter_normalised,
      date_spine.current_week_snap_true,
      summary_starting.close_fiscal_quarter_date,
      summary_starting.close_fiscal_quarter_name,
      summary_starting.report_role_level_1,
      summary_starting.report_role_level_2,
      summary_starting.report_role_level_3,
      summary_starting.report_geo_pubsec_segment,
      summary_starting.forecast_category_name,
      summary_starting.relative_quarter,
      summary_starting.open_pipe
    FROM summary_starting
    CROSS JOIN date_spine
)
,

ending_state_current_q_pushes AS (

    SELECT
      starting.dim_crm_opportunity_id,
      starting.close_fiscal_quarter_date,
      starting.close_fiscal_quarter_name,
      starting.report_role_level_1,
      starting.report_role_level_2,
      starting.report_role_level_3,
      starting.report_geo_pubsec_segment,
      starting.forecast_category_name,
      starting.relative_quarter,
      dim_date.week_of_fiscal_quarter_normalised,
      mart_crm_opportunity_daily_snapshot.net_arr         AS pushed_pipe
    FROM starting_pipe_current_q AS starting  -- Only opportunities from starting pipeline
    INNER JOIN mart_crm_opportunity_daily_snapshot
        ON starting.dim_crm_opportunity_id = mart_crm_opportunity_daily_snapshot.dim_crm_opportunity_id
    LEFT JOIN dim_date
        ON mart_crm_opportunity_daily_snapshot.snapshot_date = dim_date.date_actual
    WHERE
      mart_crm_opportunity_daily_snapshot.close_fiscal_quarter_date > starting.close_fiscal_quarter_date
      AND (mart_crm_opportunity_daily_snapshot.is_eligible_open_pipeline = TRUE 
            OR mart_crm_opportunity_daily_snapshot.is_lost = TRUE 
            OR mart_crm_opportunity_daily_snapshot.is_won = TRUE)
      AND smart_crm_opportunity_daily_snapshotnaps.snapshot_fiscal_quarter_date = starting.close_fiscal_quarter_date
      AND dim_date.day_of_week = 3

)
,

pushes_by_day AS (

    SELECT
      week_of_fiscal_quarter_normalised,
      close_fiscal_quarter_date,
      close_fiscal_quarter_name,
      report_role_level_1,
      report_role_level_2,
      report_role_level_3,
      report_geo_pubsec_segment,
      forecast_category_name,
      relative_quarter,
      SUM(pushed_pipe)                                   AS pushed_qtd
    FROM ending_state_current_q_pushes
    GROUP BY ALL
),


ending_state_current_q_bookings AS (
    SELECT
      starting.dim_crm_opportunity_id,
      starting.close_fiscal_quarter_date,
      starting.close_fiscal_quarter_name,
      starting.report_role_level_1,
      starting.report_role_level_2,
      starting.report_role_level_3,
      starting.report_geo_pubsec_segment,
      starting.forecast_category_name,
      starting.relative_quarter,
      s.week_of_fiscal_quarter_normalised,
      mart_crm_opportunity_daily_snapshot.net_arr        AS bookings
    FROM starting_pipe_current_q AS starting  -- Only opportunities from starting pipeline
    INNER JOIN mart_crm_opportunity_daily_snapshot AS snaps
        ON starting.dim_crm_opportunity_id = snaps.dim_crm_opportunity_id
    LEFT JOIN common.dim_date AS s
        ON snaps.snapshot_date = s.date_actual
    WHERE
        snaps.fpa_master_bookings_flag = TRUE
        AND snaps.close_fiscal_quarter_date = starting.close_fiscal_quarter_date  -- Must have closed in the quarter it was forecast for
        AND snaps.snapshot_fiscal_quarter_date = snaps.close_fiscal_quarter_date
        AND s.day_of_week = 3
        AND snaps.close_date <= snaps.snapshot_date

)
,

bookings_by_day AS (
    SELECT
        week_of_fiscal_quarter_normalised,
        close_fiscal_quarter_date,
        close_fiscal_quarter_name,
        report_role_level_1,
        report_role_level_2,
        report_role_level_3,
        report_geo_pubsec_segment,
        forecast_category_name,
        relative_quarter,
        SUM(bookings) AS booked_qtd
    FROM ending_state_current_q_bookings
    GROUP BY ALL
)

SELECT
    fs.week_of_fiscal_quarter_normalised,
    fs.current_week_of_fiscal_quarter_normalised,
    fs.current_week_snap_true,
    fs.relative_quarter,
    fs.close_fiscal_quarter_name,
    fs.report_role_level_1,
    fs.report_role_level_2,
    fs.report_role_level_3,
    fs.forecast_category_name,
    fs.open_pipe AS starting_open_pipe,
    COALESCE(
        SUM(p.pushed_qtd),
        0
    )            AS pushed_qtd,
    COALESCE(
        SUM(b.booked_qtd),
        0
    )            AS booked_qtd
FROM full_spine AS fs
LEFT JOIN pushes_by_day AS p
    ON fs.week_of_fiscal_quarter_normalised = p.week_of_fiscal_quarter_normalised
    AND fs.close_fiscal_quarter_date = p.close_fiscal_quarter_date
    AND fs.close_fiscal_quarter_name = p.close_fiscal_quarter_name
    AND fs.report_role_level_1 = p.report_role_level_1
    AND fs.report_role_level_2 = p.report_role_level_2
    AND fs.report_role_level_3 = p.report_role_level_3
    AND fs.report_geo_pubsec_segment = p.report_geo_pubsec_segment
    AND fs.forecast_category_name = p.forecast_category_name
    AND fs.relative_quarter = p.relative_quarter
LEFT JOIN bookings_by_day AS b
    ON fs.week_of_fiscal_quarter_normalised = b.week_of_fiscal_quarter_normalised
    AND fs.close_fiscal_quarter_date = b.close_fiscal_quarter_date
    AND fs.close_fiscal_quarter_name = b.close_fiscal_quarter_name
    AND fs.report_role_level_1 = b.report_role_level_1
    AND fs.report_role_level_2 = b.report_role_level_2
    AND fs.report_role_level_3 = b.report_role_level_3
    AND fs.report_geo_pubsec_segment = b.report_geo_pubsec_segment
    AND fs.forecast_category_name = b.forecast_category_name
    AND fs.relative_quarter = b.relative_quarter
GROUP BY ALL
ORDER BY
    fs.close_fiscal_quarter_name,
    fs.report_role_level_1,
    fs.report_role_level_2,
    fs.report_role_level_3,
    fs.forecast_category_name,
    fs.week_of_fiscal_quarter_normalised
