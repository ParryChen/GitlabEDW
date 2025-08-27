{{ config(
    tags=["mnpi_exception"]
) }}

{{ simple_cte([
    ('dim_crm_account_daily_snapshot', 'restricted_safe_common.dim_crm_account_daily_snapshot'),
    ('dim_crm_user', 'dim_crm_user'),
    ('dim_crm_user_hierarchy', 'dim_crm_user_hierarchy'),
    ('dim_date', 'dim_date'),
    ('sfdc_task', 'raw.salesforce_v2_stitch.task')
]) }}

, meetings_set_prep AS (

    SELECT DISTINCT
        DATE(DATEADD('hour', 4, sfdc_task.createddate)) AS created_date,
        sfdc_task.id AS task_id,
        sfdc_task.accountid,
        DATE(DATEADD('hour', 4, sfdc_task.activitydate)) AS activity_date,
        sfdc_task.assigned_to_role__c,
        sfdc_task.ownerid,
        dim_crm_user_hierarchy.dim_crm_user_hierarchy_sk
    FROM sfdc_task
    LEFT JOIN dim_crm_user 
        ON sfdc_task.ownerid = dim_crm_user.dim_crm_user_id
    LEFT JOIN dim_crm_user_hierarchy 
        ON sfdc_task.assigned_to_role__c = dim_crm_user_hierarchy.crm_user_role_name
    WHERE sfdc_task.status IN ('Completed', 'Open')
        AND sfdc_task.type IN ('Customer Onsite', 'Exec Alignment', 'Meeting')
        AND DATE(sfdc_task.createddate) >= '2024-02-01'
        AND sfdc_task.subject NOT ILIKE '%cadence%'
        AND sfdc_task.subject NOT ILIKE '%cancelled%'
        AND sfdc_task.subject NOT ILIKE '%canceled%'
        AND sfdc_task.subject NOT ILIKE '%cancel%'
        AND sfdc_task.subject NOT ILIKE '%weekly%'
        AND sfdc_task.subject NOT ILIKE '%bi-weekly%'
        AND sfdc_task.subject NOT ILIKE '%working session%'
        AND sfdc_task.subject NOT ILIKE '%daily%'
        AND sfdc_task.subject NOT ILIKE '%monthly%'
        AND sfdc_task.subject NOT ILIKE '%internal%'
        AND sfdc_task.subject NOT ILIKE '%office hours%'
        AND sfdc_task.subject NOT ILIKE '%check up%'
        AND sfdc_task.subject NOT ILIKE '%fortnightly%'

)

, meetings_set AS (

    SELECT
        meetings_set_prep.created_date AS date_actual,
        dim_date.fiscal_quarter_name_fy,
        dim_date.fiscal_year,
        meetings_set_prep.dim_crm_user_hierarchy_sk,
        COUNT(DISTINCT meetings_set_prep.task_id) AS meetings_set,
        NULL AS meetings_completed
    FROM dim_crm_account_daily_snapshot 
    LEFT JOIN meetings_set_prep 
        ON dim_crm_account_daily_snapshot.dim_crm_account_id = meetings_set_prep.accountid
        AND dim_crm_account_daily_snapshot.dim_crm_user_id = meetings_set_prep.ownerid
    LEFT JOIN dim_date
        ON meetings_set_prep.created_date = dim_date.date_actual
    WHERE dim_crm_account_daily_snapshot.carr_account_family < 200 -- fo filter
        AND dim_crm_account_daily_snapshot.snapshot_date = meetings_set_prep.created_date -- fo filter
    GROUP BY 1, 2, 3, 4

)

, meetings_completed_prep AS (

    SELECT
        sfdc_task.accountid,
        sfdc_task.ownerid,
        DATE(DATEADD('hour', 4, sfdc_task.activitydate)) AS activity_date,
        CASE 
            WHEN sfdc_task.type = 'Meeting' THEN 1 
        END AS mtgs
    FROM sfdc_task
    LEFT JOIN dim_date 
        ON DATE(sfdc_task.activitydate) = dim_date.date_actual
    WHERE sfdc_task.createdbyid = '005PL000003q1O6YAI'
        AND sfdc_task.type = 'Meeting'
        AND (
            sfdc_task.status = 'Completed' 
            OR (
                DATE(sfdc_task.activitydate) <= dim_date.current_date_actual 
                AND LOWER(sfdc_task.subject) NOT LIKE '%cancel%'
            )
        )
        AND LOWER(sfdc_task.subject) NOT LIKE '%stc weekly success%'
        AND dim_date.first_day_of_fiscal_year = dim_date.current_first_day_of_fiscal_year

)

, meetings_completed AS (

    SELECT
        meetings_completed_prep.activity_date AS date_actual,
        dim_date.fiscal_quarter_name_fy,
        dim_date.fiscal_year,
        dim_crm_user.dim_crm_user_hierarchy_sk,
        NULL AS meetings_set,
        SUM(meetings_completed_prep.mtgs) AS meetings_completed
    FROM dim_crm_account_daily_snapshot 
    LEFT JOIN meetings_completed_prep 
        ON dim_crm_account_daily_snapshot.dim_crm_account_id = meetings_completed_prep.accountid
        AND dim_crm_account_daily_snapshot.dim_crm_user_id = meetings_completed_prep.ownerid
    LEFT JOIN dim_crm_user 
        ON dim_crm_account_daily_snapshot.dim_crm_user_id = dim_crm_user.dim_crm_user_id
    LEFT JOIN dim_date 
        ON meetings_completed_prep.activity_date = dim_date.date_actual
    WHERE dim_crm_account_daily_snapshot.carr_account_family < 200
        AND dim_crm_account_daily_snapshot.snapshot_date = meetings_completed_prep.activity_date
    GROUP BY ALL

)

, unioned AS (

    SELECT *
    FROM meetings_set

    UNION ALL

    SELECT *
    FROM meetings_completed

)

, final AS (

    SELECT
        unioned.date_actual AS activity_date,
        DATEADD('day', -7, CURRENT_DATE) AS one_week_ago_date,
        IFF(
            DATE_TRUNC('week', unioned.date_actual) = DATE_TRUNC('week', CURRENT_DATE), 
            TRUE, 
            FALSE
        ) AS is_past_week_flag,
        dim_date.is_last_week_from_current_date AS is_last_week_flag,
        dim_date.is_last_week_of_prior_quarter,
        unioned.fiscal_quarter_name_fy,
        dim_date.first_day_of_fiscal_quarter,
        unioned.fiscal_year,
        dim_date.first_day_of_fiscal_year,
        dim_crm_user_hierarchy.crm_user_role_level_1,
        dim_crm_user_hierarchy.crm_user_role_level_2,
        dim_crm_user_hierarchy.crm_user_role_level_3,
        SUM(unioned.meetings_completed) AS meetings_completed,
        SUM(unioned.meetings_set) AS meetings_set
    FROM unioned
    FULL OUTER JOIN dim_crm_user_hierarchy
        ON unioned.dim_crm_user_hierarchy_sk = dim_crm_user_hierarchy.dim_crm_user_hierarchy_sk
    LEFT JOIN dim_date
        ON unioned.date_actual = dim_date.date_actual
    GROUP BY ALL

)

{{ dbt_audit(
    cte_ref="final",
    created_by="@user",
    updated_by="@user", 
    created_date="2025-01-08",
    updated_date="2025-01-08"
) }}