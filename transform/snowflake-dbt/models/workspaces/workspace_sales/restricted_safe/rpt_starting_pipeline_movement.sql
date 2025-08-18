WITH
starting_pipe_current_q AS (
    SELECT
    snap.dim_crm_opportunity_id,
    snap.close_fiscal_quarter_date,
    snap.close_fiscal_quarter_name,
    snap.net_arr                                                                             AS open_pipe,
    snap.report_role_level_1,
    snap.report_role_level_2,
    snap.report_role_level_3,
    snap.report_geo_pubsec_segment,
    snap.forecast_category_name,
    DATEDIFF(QUARTER, snap.close_fiscal_quarter_date, s.current_first_day_of_fiscal_quarter) AS relative_quarter
    FROM restricted_safe_common_mart_sales.mart_crm_opportunity_daily_snapshot AS snap
    LEFT JOIN common.dim_date AS s
        ON snap.snapshot_date = s.date_actual
    WHERE
    s.is_third_business_day_of_fiscal_quarter = TRUE
    AND is_eligible_open_pipeline
    AND
    (
      snap.close_fiscal_quarter_date <= s.current_first_day_of_fiscal_quarter
      AND
      snap.close_fiscal_quarter_date >= DATEADD(QUARTER, -5, s.current_first_day_of_fiscal_quarter)
    )
    AND snap.snapshot_fiscal_quarter_date = snap.close_fiscal_quarter_date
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
    SUM(open_pipe) AS open_pipe
    FROM starting_pipe_current_q
    GROUP BY ALL
),

-- Create date spine with current_day_of_fiscal_quarter_normalised
date_spine AS (
    SELECT DISTINCT
        a.week_of_fiscal_quarter_normalised,
        MAX(a.current_week_of_fiscal_quarter_normalised) AS current_week_of_fiscal_quarter_normalised,
        MAX(CASE
            WHEN a.week_of_fiscal_quarter_normalised = a.current_week_of_fiscal_quarter_normalised
            THEN b.day_of_week - 1
        END) >= 3                                        AS current_week_snap_true
    FROM common.dim_date AS a
    LEFT JOIN common.dim_date AS b
    ON a.current_date_actual = b.date_actual
    WHERE b.day_of_fiscal_quarter_normalised BETWEEN 1 AND 90
    GROUP BY ALL
),

-- Cross join to create full spine with all dimension combinations and all days
full_spine AS (
    SELECT
        ds.week_of_fiscal_quarter_normalised,
        ds.current_week_of_fiscal_quarter_normalised,
        ds.current_week_snap_true,
        ss.close_fiscal_quarter_date,
        ss.close_fiscal_quarter_name,
        ss.report_role_level_1,
        ss.report_role_level_2,
        ss.report_role_level_3,
        ss.report_geo_pubsec_segment,
        ss.forecast_category_name,
        ss.relative_quarter,
        ss.open_pipe
    FROM summary_starting AS ss
    CROSS JOIN date_spine AS ds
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
    s.week_of_fiscal_quarter_normalised,
    snaps.net_arr AS pushed_pipe
    FROM starting_pipe_current_q AS starting  -- Only opportunities from starting pipeline
    INNER JOIN prod.restricted_safe_common_mart_sales.mart_crm_opportunity_daily_snapshot AS snaps
        ON starting.dim_crm_opportunity_id = snaps.dim_crm_opportunity_id
    LEFT JOIN common.dim_date AS s
        ON snaps.snapshot_date = s.date_actual
    WHERE
     snaps.close_fiscal_quarter_date > starting.close_fiscal_quarter_date
        AND (snaps.is_eligible_open_pipeline = TRUE OR snaps.is_lost = TRUE OR snaps.is_won = TRUE)
        AND snaps.snapshot_fiscal_quarter_date = starting.close_fiscal_quarter_date
        AND s.day_of_week = 3
        -- AND starting.report_role_level_3 = 'AMER_EAST_LATAM'
        -- AND starting.close_fiscal_quarter_date ='2024-11-01'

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
        SUM(pushed_pipe) AS pushed_qtd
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
    snaps.net_arr AS bookings
    FROM starting_pipe_current_q AS starting  -- Only opportunities from starting pipeline
    INNER JOIN prod.restricted_safe_common_mart_sales.mart_crm_opportunity_daily_snapshot AS snaps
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
