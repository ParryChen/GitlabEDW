{{ simple_cte([
    ('dim_date', 'dim_date'),
    ('mart_crm_opportunity_daily_snapshot', 'mart_crm_opportunity_daily_snapshot'),
]) }},

-- spine
fourth_day AS (SELECT DISTINCT dim_date.FIRST_DAY_OF_FISCAL_QUARTER as snapshot_fiscal_quarter_date,
                           FISCAL_QUARTER_NAME_FY       AS snapshot_fiscal_quarter_name_fy,
                           DIM_CRM_CURRENT_ACCOUNT_SET_HIERARCHY_SK,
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
                           report_role_level_4,
                           REPORT_ROLE_LEVEL_1,
                           4 AS snapshot_day_of_fiscal_quarter,
                           'fourth day' AS source
                    FROM MART_CRM_OPPORTUNITY_DAILY_SNAPSHOT
                             LEFT JOIN DIM_DATE
                                       ON MART_CRM_OPPORTUNITY_DAILY_SNAPSHOT.SNAPSHOT_DATE = DIM_DATE.DATE_ACTUAL
                    WHERE fiscal_year IN ('2024','2025')
                      AND IS_OPEN = TRUE -- is open
                      AND IS_ELIGIBLE_OPEN_PIPELINE = TRUE -- is eligible open pipe
                      AND SNAPSHOT_FISCAL_QUARTER_DATE = CLOSE_FISCAL_QUARTER_DATE --is closing this snapshot quarter on day 4
                      AND close_fiscal_quarter_date IS NOT NULL -- has a close date
                      AND DAY_OF_FISCAL_QUARTER_NORMALISED = 4 -- is four days after first day of quarter
                      AND close_fiscal_quarter_date IS NOT NULL -- has a close date

)

-- this just filters down mart_crm_opportunity
, base as (
    SELECT DISTINCT
        dim_date.FIRST_DAY_OF_FISCAL_QUARTER as snapshot_fiscal_quarter_date,
                           FISCAL_QUARTER_NAME_FY       AS snapshot_fiscal_quarter_name_fy,
                           DIM_CRM_CURRENT_ACCOUNT_SET_HIERARCHY_SK,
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
                
        report_role_level_4,
        REPORT_ROLE_LEVEL_1,
        DAY_OF_FISCAL_QUARTER_NORMALISED AS snapshot_day_of_fiscal_quarter,
                           'base' AS source
    FROM MART_CRM_OPPORTUNITY_DAILY_SNAPSHOT
    LEFT JOIN DIM_DATE
    ON MART_CRM_OPPORTUNITY_DAILY_SNAPSHOT.SNAPSHOT_DATE = DIM_DATE.DATE_ACTUAL
    WHERE   FISCAL_YEAR IN ('2024','2025')
    AND (snapshot_date = LAST_DAY_OF_FISCAL_QUARTER -- last day of quarter
    OR DAY_OF_FISCAL_QUARTER_NORMALISED = 4  --)-- fourth day of quarter)
    OR (snapshot_day_of_fiscal_quarter % 5 = 0) )   -- 5th day
    )

, day_nintey_four AS (
    SELECT DISTINCT dim_date.FIRST_DAY_OF_FISCAL_QUARTER as snapshot_fiscal_quarter_date,
                           FISCAL_QUARTER_NAME_FY       AS snapshot_fiscal_quarter_name_fy,
                           DIM_CRM_CURRENT_ACCOUNT_SET_HIERARCHY_SK,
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
        report_role_level_4,
        REPORT_ROLE_LEVEL_1,
        DAY_OF_FISCAL_QUARTER_NORMALISED AS snapshot_day_of_fiscal_quarter,
                           'day 94' AS source
    FROM base
    LEFT JOIN dim_date
    ON base.snapshot_fiscal_quarter_date = DATEADD('month',3,DATE_ACTUAL)
    WHERE snapshot_day_of_fiscal_quarter = 4 -- creates day 94
)

, unioned AS (
SELECT *
FROM fourth_day

UNION ALL

SELECT *
FROM base

UNION ALL

SELECT *
FROM day_nintey_four

)

SELECT *
FROM unioned