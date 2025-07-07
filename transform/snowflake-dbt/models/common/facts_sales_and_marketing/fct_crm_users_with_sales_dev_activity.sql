{{ config(
    tags=["mnpi_exception"]
) }}

{{ simple_cte([
    ('prep_crm_event','prep_crm_event'),
    ('dim_crm_user_daily_snapshot','dim_crm_user_daily_snapshot'),
    ('prep_crm_task','prep_crm_task'),
    ('fct_crm_person','fct_crm_person'),
    ('dim_date','dim_date'),
    ('dim_crm_user', 'dim_crm_user'),
    ('dim_crm_user_hierarchy', 'dim_crm_user_hierarchy')
]) }}

, prep_crm_event AS (

    SELECT
      sfdc_record_id,
      event_date
    FROM prep_crm_event
    LEFT JOIN dim_crm_user_daily_snapshot AS event_user_id 
      ON prep_crm_event.dim_crm_user_id = event_user_id.dim_crm_user_id 
    LEFT JOIN dim_crm_user_daily_snapshot AS event_booked_by_id
      ON prep_crm_event.booked_by_employee_number = event_booked_by_id.employee_number
    WHERE prep_crm_event.is_deleted = FALSE
      AND (event_user_id.user_role_name LIKE '%BDR%' 
      OR event_booked_by_id.user_role_name LIKE '%BDR%' 
      OR event_user_id.user_role_name LIKE '%SDR%' 
      OR event_booked_by_id.user_role_name LIKE '%SDR%'
      OR event_user_id.user_role_name LIKE '%XDR%' 
      OR event_booked_by_id.user_role_name LIKE '%XDR%'
      OR event_user_id.title LIKE '%BDR%'
      OR event_booked_by_id.title LIKE '%BDR%' 
      OR event_user_id.title LIKE '%Business Development Rep%'  
      OR event_booked_by_id.title LIKE '%Business Development Rep%'
      OR event_user_id.title LIKE '%Business Development Team%'  
      OR event_booked_by_id.title LIKE '%Business Development Team%'   
      OR event_user_id.title LIKE '%SDR%' 
      OR event_booked_by_id.title LIKE '%SDR%'
      OR event_user_id.title LIKE '%Sales Development Rep%' 
      OR event_booked_by_id.title LIKE '%Sales Development Rep%'
      OR event_user_id.title LIKE '%Sales Development Manager%' 
      OR event_booked_by_id.title LIKE '%Sales Development Manager%'
      OR event_user_id.title LIKE '%Sales Development Team%' 
      OR event_booked_by_id.title LIKE '%Sales Development Team%'
      OR event_user_id.title LIKE '%XDR%' 
      OR event_booked_by_id.title LIKE '%XDR%' ) 

), prep_crm_task AS (

    SELECT
      sfdc_record_id,
      task_completed_date
    FROM prep_crm_task
    LEFT JOIN dim_crm_user_daily_snapshot
      ON prep_crm_task.dim_crm_user_id = dim_crm_user_daily_snapshot.dim_crm_user_id
    WHERE prep_crm_task.is_deleted = 'FALSE'
      AND (dim_crm_user_daily_snapshot.user_role_name LIKE '%BDR%' 
      OR dim_crm_user_daily_snapshot.user_role_name LIKE '%SDR%' 
      OR dim_crm_user_daily_snapshot.user_role_name LIKE '%XDR%' 
      OR dim_crm_user_daily_snapshot.title LIKE '%BDR%' 
      OR dim_crm_user_daily_snapshot.title LIKE '%Business Development Rep%'
      OR dim_crm_user_daily_snapshot.title LIKE '%Business Development Team%' 
      OR dim_crm_user_daily_snapshot.title LIKE '%SDR%' 
      OR dim_crm_user_daily_snapshot.title LIKE '%Sales Development Rep%'
      OR dim_crm_user_daily_snapshot.title LIKE '%Sales Development Manager%'
      OR dim_crm_user_daily_snapshot.title LIKE '%Sales Development Team%'
      OR dim_crm_user_daily_snapshot.title LIKE '%XDR%' )

), final AS (

    SELECT
      sfdc_record_id,
      MAX(event_date) AS activity_date
    FROM prep_crm_event
    WHERE event_date BETWEEN '2023-01-01' AND CURRENT_DATE
    GROUP BY 1
    UNION
    SELECT
      sfdc_record_id,
      MAX(task_completed_date) AS activity_date
    FROM prep_crm_task
    WHERE task_completed_date BETWEEN '2023-01-01' AND CURRENT_DATE
    GROUP BY 1

)

SELECT *
FROM final