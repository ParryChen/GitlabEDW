{{ simple_cte([
    ('dim_date', 'dim_date'),
    ('mart_crm_opportunity_daily_snapshot', 'mart_crm_opportunity_daily_snapshot'),
]) }},

final as (
    SELECT
        SNAPSHOT_FISCAL_QUARTER_DATE as starting_snapshot_fiscal_quarter_date,
        FISCAL_QUARTER_NAME_FY AS starting_snapshot_fiscal_quarter_name_fy,
        DIM_CRM_CURRENT_ACCOUNT_SET_HIERARCHY_SK,
        ORDER_TYPE,
        ORDER_TYPE_GROUPED,
        SALES_QUALIFIED_SOURCE_NAME,
        STAGE_NAME,
        IS_STAGE_3_PLUS,
        IS_STAGE_4_PLUS,
        REPORT_ROLE_LEVEL_1,
        CASE
            WHEN report_role_level_2 IS NULL
                THEN report_role_level_1
            ELSE report_role_level_2
        END AS report_role_level_2,
        CASE
            WHEN report_role_level_3 IS NULL AND report_role_level_2 IS NULL
                THEN report_role_level_1
            WHEN report_role_level_3 IS NULL AND report_role_level_2 IS NOT NULL
                THEN report_role_level_2
            WHEN report_role_level_3 IS NOT NULL AND report_role_level_3 LIKE ('EMEA_COMM_NEUR%')
                THEN report_role_level_4
            WHEN report_role_level_3 LIKE ('EMEA_META%') THEN 'EMEA_META'
            WHEN report_role_level_3 LIKE ('EMEA_TELCO%') THEN 'EMEA_TELCO'
            WHEN report_role_level_3 LIKE ('APJ_JAPAN%') THEN 'APJ_JAPAN'
            ELSE report_role_level_3
        END AS report_role_level_3,
        SUM(OPEN_1PLUS_NET_ARR) as starting_arr,
        COUNT(DIM_CRM_OPPORTUNITY_ID) as count_starting_opps,
        COUNT(DISTINCT DIM_CRM_OPPORTUNITY_ID) AS countd_starting_opps
    FROM MART_CRM_OPPORTUNITY_DAILY_SNAPSHOT
    LEFT JOIN DIM_DATE
    ON MART_CRM_OPPORTUNITY_DAILY_SNAPSHOT.SNAPSHOT_DATE = DIM_DATE.DATE_ACTUAL
    WHERE fiscal_year IN ('2024','2025')
        AND IS_OPEN = TRUE  -- is open
            AND IS_ELIGIBLE_OPEN_PIPELINE = TRUE                           -- is eligible open pipe
            AND SNAPSHOT_FISCAL_QUARTER_DATE = CLOSE_FISCAL_QUARTER_DATE    --is closing this snapshot quarter on day 4
            AND close_fiscal_quarter_date IS NOT NULL                       -- has a close date
            AND DAY_OF_FISCAL_QUARTER_NORMALISED = 4              -- is four days after first day of quarter
            AND close_fiscal_quarter_date IS NOT NULL                       -- has a close date
    GROUP BY 1,2,3,4,5,6,7,8,9,10,11,12
)

SELECT * 
FROM final