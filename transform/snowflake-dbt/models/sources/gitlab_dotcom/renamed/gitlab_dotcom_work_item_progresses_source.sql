{{ config({
    "materialized": "view"
    })
}}   

WITH all_work_item_progresses AS (

  SELECT  
    issue_id::NUMBER                                         AS issue_id,
    reminder_frequency::NUMBER                               AS reminder_frequency,
    created_at::TIMESTAMP                                    AS work_item_progresses_created_at ,         
    updated_at::TIMESTAMP                                    AS work_item_progresses_updated_at
  FROM {{ ref('gitlab_dotcom_work_item_progresses') }}
  
), 

internal_only AS (

  SELECT
    issue_id::NUMBER                                         AS issue_id,
    progress::NUMBER                                         AS progress  
  FROM {{ ref('gitlab_dotcom_work_item_progresses_internal_only') }}
  
),

combined AS (

  SELECT
    all_work_item_progresses.issue_id                        AS issue_id,
    all_work_item_progresses.reminder_frequency              AS reminder_frequency,
    all_work_item_progresses.work_item_progresses_created_at AS work_item_progresses_created_at,
    all_work_item_progresses.work_item_progresses_updated_at AS work_item_progresses_updated_at,
    internal_only.progress                                   AS progress
  FROM all_work_item_progresses
  LEFT JOIN internal_only 
    ON internal_only.issue_id = all_work_item_progresses.issue_id
  
)

SELECT *
FROM combined
