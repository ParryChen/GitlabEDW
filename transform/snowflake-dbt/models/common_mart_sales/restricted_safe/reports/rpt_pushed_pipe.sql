WITH mart_crm_opportunity_daily_snapshot AS (

    SELECT *
    FROM prod.restricted_safe_common_mart_sales.mart_crm_opportunity_daily_snapshot
    WHERE snapshot_fiscal_year >= current_fiscal_year - 1
        AND close_fiscal_year >= current_fiscal_year - 2
)

   , dim_date AS (

    SELECT *
    FROM prod.common.dim_date
)

-- find all of the opportunities that are open and projected to close as of day 4
-- including their dimensional information here, so that when we create the opportunity spine later it has the static dimensions, so if an opportunity gets deleted, the spine will provide that information
   , fourth_day_opportunities AS (

    SELECT DISTINCT
        dim_crm_opportunity_id AS starting_opp_id,
        net_arr AS starting_net_arr,
        snapshot_fiscal_quarter_date AS starting_snapshot_fiscal_quarter_date,
        dim_date.last_day_of_fiscal_quarter AS starting_snapshot_last_day_of_fiscal_quarter,
        dim_date.FISCAL_QUARTER_NAME_FY as snapshot_fiscal_quarter_name_fy,
        snapshot_date AS opp_snapshot_date,
        -- dimension information
        report_area,
        report_geo,
        report_region,
        sales_qualified_source_name,
        order_type_grouped,
        deal_path_name,
        product_category,
        report_role_level_1,
        COALESCE(report_role_level_2, report_role_level_1) AS report_role_level_2,
        CASE
            WHEN report_role_level_3 IS NULL AND report_role_level_2 IS NULL THEN report_role_level_1
            WHEN report_role_level_3 IS NULL AND report_role_level_2 IS NOT NULL THEN report_role_level_2
            WHEN report_role_level_3 IS NOT NULL AND report_role_level_3 LIKE ('emea_comm_neur%') THEN report_role_level_4
            WHEN report_role_level_3 LIKE ('emea_meta%') THEN 'emea_meta'
            WHEN report_role_level_3 LIKE ('emea_telco%') THEN 'emea_telco'
            WHEN report_role_level_3 LIKE ('apj_japan%') THEN 'apj_japan'
            ELSE report_role_level_3
            END AS report_role_level_3,
        dim_date.fiscal_year,
        -- join keys
        dim_crm_current_account_set_hierarchy_sk,
        order_type,
        --test
        dim_date.current_fiscal_year,
        IS_ELIGIBLE_OPEN_PIPELINE
    FROM mart_crm_opportunity_daily_snapshot
    LEFT JOIN dim_date
        ON mart_crm_opportunity_daily_snapshot.snapshot_date = dim_date.date_actual
    WHERE is_open = TRUE  -- is open
        AND is_eligible_open_pipeline = TRUE  -- is eligible open pipe
        AND snapshot_fiscal_quarter_date = close_fiscal_quarter_date  --is closing this snapshot quarter on day 4
        AND close_fiscal_quarter_date IS NOT NULL  -- has a close date
        AND day_of_fiscal_quarter_normalised = 4  -- is four days after first day of quarter
)

-- create a spine with every included opportunity & day in the quarter
-- we will join to this later on to maintain rows and information for opps that get deleted
   , in_quarter_spine AS (

    SELECT
        fourth_day_opportunities.starting_opp_id AS opportunity_id,
        dim_date.date_actual AS snapshot_date_actual,
        dim_date.fiscal_quarter_name_fy AS snapshot_fiscal_quarter_name_fy,
        dim_date.day_of_fiscal_quarter_normalised AS snapshot_day_of_fiscal_quarter,
        fourth_day_opportunities.starting_snapshot_fiscal_quarter_date,
        fourth_day_opportunities.starting_net_arr,
        -- dimension information
        report_area,
        report_geo,
        report_region,
        sales_qualified_source_name,
        order_type_grouped,
        deal_path_name,
        product_category,
        report_role_level_1,
        report_role_level_2,
        report_role_level_3,
        fourth_day_opportunities.fiscal_year,
        -- join keys
        dim_crm_current_account_set_hierarchy_sk,
        order_type,
        'iq' AS source
    FROM fourth_day_opportunities
    CROSS JOIN dim_date
    WHERE dim_date.date_actual BETWEEN fourth_day_opportunities.opp_snapshot_date --between day 4 and last day of quarter
        AND fourth_day_opportunities.starting_snapshot_last_day_of_fiscal_quarter
        AND snapshot_date_actual <= current_date
)

-- due to the normalized day 4, we need to figure out what 'day 94' is before we can create records for it
   , day_nintey_four AS (

    SELECT DISTINCT
        mart_crm_opportunity_daily_snapshot.snapshot_date,
        current_quarter.date_actual AS current_q_date_actual,
        prior_quarter.date_actual AS prior_q_date_actual,
        '94' AS day_of_quarter,
        current_quarter.fiscal_quarter_name_fy AS cq_fiscal_quarter_name,
        prior_quarter.fiscal_quarter_name_fy AS pq_fiscal_quarter_name_fy,
        prior_quarter.first_day_of_fiscal_quarter AS pq_first_day_of_fiscal_quarter
    FROM mart_crm_opportunity_daily_snapshot
    LEFT JOIN dim_date AS current_quarter
        ON mart_crm_opportunity_daily_snapshot.snapshot_date = current_quarter.date_actual
    LEFT JOIN dim_date AS prior_quarter
        ON current_quarter.date_actual = DATEADD('month', 3, prior_quarter.date_actual)
    WHERE prior_quarter.day_of_fiscal_quarter_normalised = 4
        AND current_quarter.fiscal_year > current_quarter.current_fiscal_year - 2
        AND current_quarter.fiscal_year <= current_quarter.current_fiscal_year
)

-- this provides one more row for each opportunity, per quarter, so we always have a 'day 94' for every opportunity in the spine
   , day_ninetey_four_spine AS (

    SELECT
        fourth_day_opportunities.starting_opp_id AS opportunity_id,
        day_nintey_four.current_q_date_actual AS snapshot_date_actual,
        day_nintey_four.pq_fiscal_quarter_name_fy AS snapshot_fiscal_quarter_name_fy,
        '94' AS snapshot_day_of_fiscal_quarter,
        fourth_day_opportunities.starting_snapshot_fiscal_quarter_date,
        fourth_day_opportunities.starting_net_arr,
        -- dimension information
        report_area,
        report_geo,
        report_region,
        sales_qualified_source_name,
        order_type_grouped,
        deal_path_name,
        product_category,
        report_role_level_1,
        report_role_level_2,
        report_role_level_3,
        fourth_day_opportunities.fiscal_year,
        -- join keys
        dim_crm_current_account_set_hierarchy_sk,
        order_type,
        '94' AS source
    FROM fourth_day_opportunities
    LEFT JOIN day_nintey_four
        ON fourth_day_opportunities.starting_snapshot_fiscal_quarter_date = day_nintey_four.pq_first_day_of_fiscal_quarter
    WHERE snapshot_date_actual <= current_date
)

   , opp_day_spine AS (

    SELECT *
    FROM in_quarter_spine

    UNION ALL

    SELECT *
    FROM day_ninetey_four_spine
)

-- creating the daily data to join with the spine - it needs to be its own CTE to handle opps that get deleted. Need to filter out the debook opps before the data gets joined to the spine, so we dont lose those records in the spine
   , daily_data AS (

    SELECT
        dim_crm_opportunity_id AS daily_data_opportunity_id,
        SNAPSHOT_DATE,
        opportunity_name,
        close_date,
        close_fiscal_quarter_date,
        MAX(snapshot_date) OVER () AS max_snapshot_date,
        --      flags
        is_open,
        is_closed,
        is_eligible_open_pipeline,
        fpa_master_bookings_flag,
        is_won,
        is_lost,
        is_stage_3_plus,
        is_stage_4_plus,
        reason_for_loss,
        --      measure
        net_arr,
        --      dimensions
        order_type_grouped,
        stage_name,
        deal_path_name,
        product_category,
        -- possibly needed join keys
        dim_crm_current_account_set_hierarchy_sk,
        order_type
    FROM mart_crm_opportunity_daily_snapshot
    WHERE COALESCE(mart_crm_opportunity_daily_snapshot.reason_for_loss, '') NOT IN ('debook at renewal', 'merged into another opportunity')
)

-- enriching the spine with the daily data
   , join_daily_and_spined_data AS (

    SELECT
        -- start with information we always want to see (from the spine)
        opp_day_spine.opportunity_id AS spine_opportunity_id,
        opp_day_spine.snapshot_date_actual AS snapshot_date, --includes day 94
        opp_day_spine.snapshot_fiscal_quarter_name_fy,
        opp_day_spine.starting_snapshot_fiscal_quarter_date AS snapshot_fiscal_quarter_date,
        opp_day_spine.starting_net_arr,
        -- static dimension information from the spine
        opp_day_spine.report_area,
        opp_day_spine.report_geo,
        opp_day_spine.report_region,
        opp_day_spine.sales_qualified_source_name,
        opp_day_spine.product_category AS original_product_category,
        opp_day_spine.report_role_level_1,
        opp_day_spine.report_role_level_2,
        opp_day_spine.report_role_level_3,
        opp_day_spine.snapshot_day_of_fiscal_quarter,
        opp_day_spine.fiscal_year,
        CASE
            WHEN opp_day_spine.source = '94' THEN TRUE
            WHEN daily_data.max_snapshot_date = opp_day_spine.snapshot_date_actual THEN TRUE
            ELSE FALSE
            END                        AS is_max_day_of_quarter,
        -- begin the daily data that will change from one day to the next
        daily_data.daily_data_opportunity_id,
        daily_data.opportunity_name,
        daily_data.close_date,
        daily_data.close_fiscal_quarter_date,
        --      flags
        daily_data.is_open,
        daily_data.is_closed,
        daily_data.is_eligible_open_pipeline,
        daily_data.fpa_master_bookings_flag,
        daily_data.is_won,
        daily_data.is_lost,
        daily_data.is_stage_3_plus,
        daily_data.is_stage_4_plus,
        daily_data.reason_for_loss,
        --      measure
        daily_data.net_arr,
        --      dimensions
        daily_data.order_type_grouped,
        daily_data.stage_name,
        daily_data.deal_path_name,
        daily_data.product_category,
        -- possibly needed join keys
        daily_data.dim_crm_current_account_set_hierarchy_sk,
        daily_data.order_type
    FROM opp_day_spine
    LEFT JOIN daily_data
        ON opp_day_spine.snapshot_date_actual = daily_data.snapshot_date
        AND opp_day_spine.opportunity_id = daily_data.daily_data_opportunity_id
    )

-- add on the movement categories to the daily data
   , movement_categories AS (

    SELECT
        *,
        CASE
            WHEN close_fiscal_quarter_date > snapshot_fiscal_quarter_date AND is_eligible_open_pipeline THEN 'push'
            WHEN close_fiscal_quarter_date > snapshot_fiscal_quarter_date AND is_won = TRUE THEN 'push'
            WHEN close_fiscal_quarter_date > snapshot_fiscal_quarter_date AND stage_name = '8-Closed Lost' THEN 'push'
            WHEN close_fiscal_quarter_date = snapshot_fiscal_quarter_date AND is_eligible_open_pipeline THEN 'open'
            WHEN close_fiscal_quarter_date = snapshot_fiscal_quarter_date AND is_won = TRUE THEN 'closed won'
            WHEN close_fiscal_quarter_date = snapshot_fiscal_quarter_date AND is_eligible_open_pipeline = FALSE AND is_won != TRUE THEN 'closed lost'
            ELSE 'other'
            END AS movement_categories,
        IFF(daily_data_opportunity_id IS NULL, TRUE, FALSE) AS is_deleted
    FROM join_daily_and_spined_data
)

SELECT *
FROM movement_categories;
