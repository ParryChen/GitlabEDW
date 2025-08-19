{{ simple_cte([
    ('dim_date', 'dim_date'),
    ('mart_crm_opportunity_daily_snapshot', 'mart_crm_opportunity_daily_snapshot')
]) }},

starting_pipe_current_q AS (

    SELECT
      mart_crm_opportunity_daily_snapshot.dim_crm_opportunity_id,
      mart_crm_opportunity_daily_snapshot.close_fiscal_quarter_date,
      mart_crm_opportunity_daily_snapshot.close_fiscal_quarter_name,
      mart_crm_opportunity_daily_snapshot.net_arr                              AS open_pipe_net_arr,
      mart_crm_opportunity_daily_snapshot.report_role_level_1,
      mart_crm_opportunity_daily_snapshot.report_role_level_2,
      mart_crm_opportunity_daily_snapshot.report_role_level_3,
      mart_crm_opportunity_daily_snapshot.report_geo_pubsec_segment,
      mart_crm_opportunity_daily_snapshot.forecast_category_name,
      DATEDIFF(
        'quarter', 
        mart_crm_opportunity_daily_snapshot.close_fiscal_quarter_date, 
        dim_date.current_first_day_of_fiscal_quarter
      )                                                                        AS relative_quarter
    FROM mart_crm_opportunity_daily_snapshot
    LEFT JOIN dim_date
      ON mart_crm_opportunity_daily_snapshot.snapshot_date = dim_date.date_actual
    WHERE
      dim_date.is_third_business_day_of_fiscal_quarter = TRUE
      AND mart_crm_opportunity_daily_snapshot.is_eligible_open_pipeline = TRUE
      AND (mart_crm_opportunity_daily_snapshot.close_fiscal_quarter_date <= dim_date.current_first_day_of_fiscal_quarter
      AND mart_crm_opportunity_daily_snapshot.close_fiscal_quarter_date >= DATEADD('quarter', -5, dim_date.current_first_day_of_fiscal_quarter))
      AND mart_crm_opportunity_daily_snapshot.snapshot_fiscal_quarter_date = opportunity.close_fiscal_quarter_date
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
      SUM(open_pipe_net_arr)                                   AS open_pipe_net_arr
    FROM starting_pipe_current_q
    GROUP BY ALL

),

-- Create date spine with current_day_of_fiscal_quarter_normalised
date_spine AS (

    SELECT
      dim_date.week_of_fiscal_quarter_normalised,
      MAX(dim_date.current_week_of_fiscal_quarter_normalised) AS current_week_of_fiscal_quarter_normalised,

      -- WIP documentation current_week_snap_true logic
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
      summary_starting.open_pipe_net_arr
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
      mart_crm_opportunity_daily_snapshot.net_arr         AS pushed_pipe_net_arr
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

),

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
      SUM(pushed_pipe_net_arr)                            AS pushed_qtd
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
      dim_date.week_of_fiscal_quarter_normalised,
      mart_crm_opportunity_daily_snapshot.net_arr        AS booked_net_arr
    FROM starting_pipe_current_q AS starting  -- Only opportunities from starting pipeline
    INNER JOIN mart_crm_opportunity_daily_snapshot
        ON starting.dim_crm_opportunity_id = mart_crm_opportunity_daily_snapshot.dim_crm_opportunity_id
    LEFT JOIN dim_date
        ON mart_crm_opportunity_daily_snapshot.snapshot_date = dim_date.date_actual
    WHERE
        mart_crm_opportunity_daily_snapshot.fpa_master_bookings_flag = TRUE
        
        -- Must have closed in the quarter it was forecast for
        AND mart_crm_opportunity_daily_snapshot.close_fiscal_quarter_date = starting.close_fiscal_quarter_date
        AND mart_crm_opportunity_daily_snapshot.snapshot_fiscal_quarter_date = mart_crm_opportunity_daily_snapshot.close_fiscal_quarter_date
        AND dim_date.day_of_week = 3
        AND mart_crm_opportunity_daily_snapshot.close_date <= mart_crm_opportunity_daily_snapshot.snapshot_date

),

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
      SUM(booked_net_arr)                                  AS booked_qtd
    FROM ending_state_current_q_bookings
    GROUP BY ALL

),

final AS (

  SELECT
    full_spine.week_of_fiscal_quarter_normalised,
    full_spine.current_week_of_fiscal_quarter_normalised,
    full_spine.current_week_snap_true,
    full_spine.relative_quarter,
    full_spine.close_fiscal_quarter_name,
    full_spine.report_role_level_1,
    full_spine.report_role_level_2,
    full_spine.report_role_level_3,
    full_spine.forecast_category_name,
    full_spine.open_pipe_net_arr                         AS starting_open_pipe,
    COALESCE(
      SUM(pushes_by_day.pushed_qtd), 0
    )                                                    AS pushed_qtd,
    COALESCE(
        SUM(bookings_by_day.booked_qtd), 0
    )                                                    AS booked_qtd
  FROM full_spine
  LEFT JOIN pushes_by_day
      ON full_spine.week_of_fiscal_quarter_normalised = pushes_by_day.week_of_fiscal_quarter_normalised
      AND full_spine.close_fiscal_quarter_date = pushes_by_day.close_fiscal_quarter_date
      AND full_spine.close_fiscal_quarter_name = pushes_by_day.close_fiscal_quarter_name
      AND full_spine.report_role_level_1 = pushes_by_day.report_role_level_1
      AND full_spine.report_role_level_2 = pushes_by_day.report_role_level_2
      AND full_spine.report_role_level_3 = pushes_by_day.report_role_level_3
      AND full_spine.report_geo_pubsec_segment = pushes_by_day.report_geo_pubsec_segment
      AND full_spine.forecast_category_name = pushes_by_day.forecast_category_name
      AND full_spine.relative_quarter = pushes_by_day.relative_quarter
  LEFT JOIN bookings_by_day
      ON full_spine.week_of_fiscal_quarter_normalised = bookings_by_day.week_of_fiscal_quarter_normalised
      AND full_spine.close_fiscal_quarter_date = bookings_by_day.close_fiscal_quarter_date
      AND full_spine.close_fiscal_quarter_name = bookings_by_day.close_fiscal_quarter_name
      AND full_spine.report_role_level_1 = bookings_by_day.report_role_level_1
      AND full_spine.report_role_level_2 = bookings_by_day.report_role_level_2
      AND full_spine.report_role_level_3 = bookings_by_day.report_role_level_3
      AND full_spine.report_geo_pubsec_segment = bookings_by_day.report_geo_pubsec_segment
      AND full_spine.forecast_category_name = bookings_by_day.forecast_category_name
      AND full_spine.relative_quarter = bookings_by_day.relative_quarter
  GROUP BY ALL

)

SELECT * FROM final