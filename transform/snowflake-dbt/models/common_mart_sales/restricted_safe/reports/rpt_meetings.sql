-- new meetings set
with  meetings_set_prep AS (
    SELECT DISTINCT

        DATE(DATEADD('hour',4,CREATEDDATE)) as created_date,
        id as task_id,
        accountid,
        DATE(DATEADD('hour',4,ACTIVITYDATE)) as activity_date,
        ASSIGNED_TO_ROLE__C,
        OWNERID,
        h.DIM_CRM_USER_HIERARCHY_SK
    FROM raw.salesforce_v2_stitch.task
    LEFT JOIN common.dim_crm_user AS u
        ON task.OWNERID = u.dim_crm_user_id
    LEFT JOIN prod.COMMON.DIM_CRM_USER_HIERARCHY h
        ON task.ASSIGNED_TO_ROLE__C = h.CRM_USER_ROLE_NAME
    WHERE STATUS IN ('Completed','Open')
    AND TYPE IN ('Customer Onsite','Exec Alignment','Meeting')
    -- AND DATE(CREATEDDATE) = '2025-07-08'
    -- AND ACTIVITYDATE >= '2025-06-24'
    AND DATE(CREATEDDATE) >= '2024-02-01'
    AND subject NOT ILIKE '%cadence%'
      AND subject NOT ILIKE '%cancelled%'
      AND subject NOT ILIKE '%canceled%'
      AND subject NOT ILIKE '%cancel%'
      AND subject NOT ILIKE '%weekly%'
      AND subject NOT ILIKE '%bi-weekly%'
      AND subject NOT ILIKE '%working session%'
      AND subject NOT ILIKE '%daily%'
      AND subject NOT ILIKE '%monthly%'
      AND subject NOT ILIKE '%internal%'
      AND subject NOT ILIKE '%office hours%'
      AND subject NOT ILIKE '%check up%'
      AND subject NOT ILIKE '%fortnightly%')
    -- ORDER BY USER_NAME, SUBJECT

, meetings_set AS (
    SELECT
        created_date as date_actual,
        FISCAL_QUARTER_NAME_FY,
        FISCAL_YEAR,
        DIM_CRM_USER_HIERARCHY_SK,
        COUNT(DISTINCT task_id) AS meetings_set,
        NULL AS meetings_completed
    FROM restricted_safe_common.dim_crm_account_daily_snapshot AS acc --needed for FO filter (imperfect)
    LEFT JOIN meetings_set_prep as activity
    ON acc.dim_crm_account_id = activity.accountid
        AND acc.dim_crm_user_id = activity.ownerid
    LEFT JOIN prod.COMMON.DIM_DATE
    ON activity.created_date = dim_date.DATE_ACTUAL
    WHERE acc.carr_account_family < 200 --fo filter
        AND acc.snapshot_date = activity.created_date -- fo filter
    GROUP BY 1,2,3,4 )

, meetings_completed_prep AS (
    SELECT
      accountid,
      ownerid,
      DATE(DATEADD('hour',4,activitydate))       AS activity_date,
      CASE WHEN type = 'Meeting' THEN 1 END      AS mtgs --if starts with 001, this is the associated account id (should match account id column); if starts with 006 this is the associated opp id
    FROM raw.salesforce_v2_stitch.task AS activity
    LEFT JOIN common.dim_date AS d
    ON DATE(activity.activitydate) = d.date_actual
    WHERE createdbyid = '005PL000003q1O6YAI'
    AND type = 'Meeting'
    AND (status = 'Completed' OR (DATE(activity.activitydate) <= d.current_date_actual AND LOWER(subject) NOT LIKE '%cancel%') AND LOWER(subject) NOT LIKE '%stc weekly success%')
    AND d.first_day_of_fiscal_year = d.current_first_day_of_fiscal_year
)

, meetings_completed AS (
SELECT
    activity_date as date_actual,
    FISCAL_QUARTER_NAME_FY,
    fiscal_year,
    u.DIM_CRM_USER_HIERARCHY_SK,
    NULL AS meetings_set,
    SUM(activity.mtgs)         AS meetings_completed
FROM restricted_safe_common.dim_crm_account_daily_snapshot AS acc
LEFT JOIN meetings_completed_prep AS activity
ON acc.dim_crm_account_id = activity.accountid
       AND acc.dim_crm_user_id = activity.ownerid
LEFT JOIN common.dim_crm_user AS u
ON acc.dim_crm_user_id = u.dim_crm_user_id
LEFT JOIN common.dim_date AS d
ON activity.activity_date = d.date_actual
WHERE acc.carr_account_family < 200
AND acc.snapshot_date = activity.activity_date
GROUP BY ALL)

, unioned AS (

    SELECT *
    FROM meetings_set

    UNION ALL

    SELECT *
    FROM meetings_completed )

,final AS (
SELECT
    unioned.DATE_ACTUAL                                                                                AS activity_date,
    DATEADD('day',-7,CURRENT_DATE)  AS one_week_ago_date,
    IFF(DATE_TRUNC('week', unioned.DATE_ACTUAL) = DATE_TRUNC('week', CURRENT_DATE), TRUE, FALSE)       AS is_past_week_flag,
    dim_date.IS_LAST_WEEK_FROM_CURRENT_DATE as is_last_week_flag,
    dim_date.IS_LAST_WEEK_OF_PRIOR_QUARTER,
    unioned.FISCAL_QUARTER_NAME_FY,
    dim_date.FIRST_DAY_OF_FISCAL_QUARTER,
    unioned.FISCAL_YEAR,
    dim_date.FIRST_DAY_OF_FISCAL_YEAR,
    CRM_USER_ROLE_LEVEL_1,
    CRM_USER_ROLE_LEVEL_2,
    CRM_USER_ROLE_LEVEL_3,
    SUM(meetings_completed) as meetings_completed,
    SUM(meetings_set) as meetings_set
FROM unioned
FULL OUTER JOIN prod.COMMON.DIM_CRM_USER_HIERARCHY
ON unioned.DIM_CRM_USER_HIERARCHY_SK = DIM_CRM_USER_HIERARCHY.DIM_CRM_USER_HIERARCHY_SK
LEFT JOIN PROD.COMMON.DIM_DATE
ON unioned.date_actual = dim_date.date_actual
GROUP BY ALL)

SELECT *
FROM final