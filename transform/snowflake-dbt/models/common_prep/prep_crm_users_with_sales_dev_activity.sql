{{ config(
    tags=["mnpi_exception"]
) }}

{{ simple_cte([
    ('prep_crm_event','prep_crm_event'),
    ('prep_crm_user_daily_snapshot','prep_crm_user_daily_snapshot'),
    ('prep_crm_task','prep_crm_task')
]) }}

, prep_crm_event AS (

    SELECT
      sfdc_record_id,
      event_date
    FROM prep_crm_event
    LEFT JOIN prep_crm_user_daily_snapshot AS event_user_id 
      ON prep_crm_event.dim_crm_user_id = event_user_id.dim_crm_user_id 
        AND prep_crm_event.event_date = event_user_id.snapshot_date 
    LEFT JOIN prep_crm_user_daily_snapshot AS event_booked_by_id
      ON prep_crm_event.booked_by_employee_number = event_booked_by_id.employee_number
        AND prep_crm_event.event_date = event_booked_by_id.snapshot_date 
    WHERE prep_crm_event.is_deleted = FALSE
      AND (event_user_id.user_role_name ILIKE ANY('%BDR%', '%SDR%', '%XDR%')
           OR event_booked_by_id.user_role_name ILIKE ANY('%BDR%', '%SDR%', '%XDR%')
           OR event_user_id.title ILIKE ANY('%BDR%', '%SDR%', '%XDR%', '%Business Development%', '%Sales Development%')
           OR event_booked_by_id.title ILIKE ANY('%BDR%', '%SDR%', '%XDR%', '%Business Development%', '%Sales Development%'))

), prep_crm_task AS (

    SELECT
      sfdc_record_id,
      task_completed_date::DATE AS task_completed_date
    FROM prep_crm_task
    LEFT JOIN prep_crm_user_daily_snapshot
      ON prep_crm_task.dim_crm_user_id = prep_crm_user_daily_snapshot.dim_crm_user_id
        AND prep_crm_task.task_completed_date::DATE = prep_crm_user_daily_snapshot.snapshot_date 
    WHERE prep_crm_task.is_deleted = 'FALSE'
      AND (prep_crm_user_daily_snapshot.user_role_name ILIKE ANY('%BDR%', '%SDR%', '%XDR%')
           OR prep_crm_user_daily_snapshot.title ILIKE ANY('%BDR%', '%SDR%', '%XDR%', '%Business Development%', '%Sales Development%'))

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