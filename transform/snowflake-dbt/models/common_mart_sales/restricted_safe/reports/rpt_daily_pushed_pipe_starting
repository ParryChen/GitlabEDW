{{ simple_cte([
    ('dim_date', 'dim_date'),
    ('mart_crm_opportunity_daily_snapshot', 'mart_crm_opportunity_daily_snapshot'),
]) }},

with fourth_day_flag AS  (
    SELECT DISTINCT
        DIM_CRM_OPPORTUNITY_ID as starting_opp_id,
        SNAPSHOT_FISCAL_QUARTER_DATE as starting_snapshot_fiscal_quarter_date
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

)

-- this just filters down mart_crm_opportunity
, base as (
    SELECT DIM_CRM_OPPORTUNITY_ID
        , OPPORTUNITY_NAME
        , SNAPSHOT_DATE
        , CLOSE_DATE
        , CLOSE_FISCAL_QUARTER_DATE
        , snapshot_fiscal_quarter_date
        , fiscal_quarter_name_fy as snapshot_fiscal_quarter_name_fy

--      flags
         , IS_OPEN
        , is_closed
        , IS_ELIGIBLE_OPEN_PIPELINE
        , FPA_MASTER_BOOKINGS_FLAG
        , IS_WON
        , IS_LOST
        , IS_STAGE_3_PLUS
        , IS_STAGE_4_PLUS
        , reason_for_loss
--      measure
         , net_arr
--      dimensions
        , REPORT_AREA
        , REPORT_GEO
        , REPORT_REGION
        , SALES_QUALIFIED_SOURCE_NAME
        , ORDER_TYPE_GROUPED
        , stage_name
        , DEAL_PATH_NAME
         , product_category
        , LAST_DAY_OF_FISCAL_QUARTER
         , REPORT_ROLE_LEVEL_1
    ,      CASE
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
            END AS report_role_level_3
         , fiscal_year
        , DAY_OF_FISCAL_QUARTER_NORMALISED as snapshot_day_of_fiscal_quarter
    -- join keys
        , DIM_CRM_CURRENT_ACCOUNT_SET_HIERARCHY_SK
        , ORDER_TYPE
    FROM MART_CRM_OPPORTUNITY_DAILY_SNAPSHOT
    LEFT JOIN DIM_DATE
    ON MART_CRM_OPPORTUNITY_DAILY_SNAPSHOT.SNAPSHOT_DATE = DIM_DATE.DATE_ACTUAL
    WHERE   FISCAL_YEAR IN ('2024','2025') --FISCAL_QUARTER_NAME_FY = 'FY25-Q1'
    AND (snapshot_date = LAST_DAY_OF_FISCAL_QUARTER -- last day of quarter
    OR DAY_OF_FISCAL_QUARTER_NORMALISED = 4  --)-- fourth day of quarter)
    OR (snapshot_day_of_fiscal_quarter % 5 = 0) )   -- 5th day
    )

, day_nintey_four AS (
    SELECT DIM_CRM_OPPORTUNITY_ID,
           OPPORTUNITY_NAME,
           SNAPSHOT_DATE,
           CLOSE_DATE,
           CLOSE_FISCAL_QUARTER_DATE,
           dim_date.FIRST_DAY_OF_FISCAL_QUARTER AS snapshot_fiscal_quarter_date,
           dim_date.fiscal_quarter_name_fy AS snapshot_fiscal_quarter_name_fy,
           IS_OPEN,
           is_closed,
           IS_ELIGIBLE_OPEN_PIPELINE,
           FPA_MASTER_BOOKINGS_FLAG,
           IS_WON,
           IS_LOST,
           IS_STAGE_3_PLUS,
           IS_STAGE_4_PLUS,
           reason_for_loss,
           net_arr,
           REPORT_AREA,
           REPORT_GEO,
           REPORT_REGION,
           SALES_QUALIFIED_SOURCE_NAME,
           ORDER_TYPE_GROUPED,
           stage_name,
           DEAL_PATH_NAME,
           product_category,
           base.LAST_DAY_OF_FISCAL_QUARTER,
           REPORT_ROLE_LEVEL_1,
           REPORT_ROLE_LEVEL_2,
           report_role_level_3,
           dim_date.fiscal_year,
           '94' AS snapshot_day_of_fiscal_quarter
        -- join keys
        , DIM_CRM_CURRENT_ACCOUNT_SET_HIERARCHY_SK
        , ORDER_TYPE
    FROM base
    LEFT JOIN dim_date
    ON base.SNAPSHOT_DATE = DATEADD('month',3,DATE_ACTUAL)
    WHERE snapshot_day_of_fiscal_quarter = 4 -- creates day 94
)

, unioned AS (
SELECT *
FROM base

UNION ALL

SELECT *
FROM day_nintey_four

)

, final AS (
SELECT *,
       -- movement categories - since we are only looking at opps that were open and predicted to close this quarter, we can use the predicted close quarter on future days to categorize
       CASE
           WHEN CLOSE_FISCAL_QUARTER_DATE > SNAPSHOT_FISCAL_QUARTER_DATE AND IS_ELIGIBLE_OPEN_PIPELINE THEN 'push'
            WHEN CLOSE_FISCAL_QUARTER_DATE > SNAPSHOT_FISCAL_QUARTER_DATE AND IS_WON = TRUE THEN 'push'
            WHEN CLOSE_FISCAL_QUARTER_DATE > SNAPSHOT_FISCAL_QUARTER_DATE AND STAGE_NAME = '8-Closed Lost' THEN 'push'
           WHEN CLOSE_FISCAL_QUARTER_DATE = SNAPSHOT_FISCAL_QUARTER_DATE AND IS_ELIGIBLE_OPEN_PIPELINE THEN 'open'
            WHEN CLOSE_FISCAL_QUARTER_DATE = SNAPSHOT_FISCAL_QUARTER_DATE AND IS_WON = TRUE THEN 'closed won'
            WHEN CLOSE_FISCAL_QUARTER_DATE = SNAPSHOT_FISCAL_QUARTER_DATE AND IS_ELIGIBLE_OPEN_PIPELINE = FALSE AND IS_WON != TRUE THEN 'closed lost'
        ELSE 'other' END as movement_categories
FROM fourth_day_flag
LEFT JOIN unioned
ON fourth_day_flag.starting_opp_id = unioned.DIM_CRM_OPPORTUNITY_ID
AND fourth_day_flag.starting_snapshot_fiscal_quarter_date = unioned.SNAPSHOT_FISCAL_QUARTER_DATE
AND FISCAL_YEAR IN ('2024','2025')
AND COALESCE(reason_for_loss,'') NOT IN ('Debook at Renewal','Merged into another opportunity')

)

SELECT *
FROM final

