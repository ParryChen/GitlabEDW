{{ config({
    "schema": "analytics",
    "materialized": "incremental",
    "unique_key": "TODO"
    })
}}

WITH days AS (

    SELECT DISTINCT
      date_day                                       AS day,
      IFF(date_day = last_day_of_month, True, False) AS is_last_day_of_month
    FROM {{ ref('date_details') }}
    WHERE date_day < CURRENT_DATE
    {% if is_incremental() %}
      AND date_day >= (SELECT MAX(day) from {{ this }})
    {% endif %}

), audit_events AS (

    SELECT
      author_id,
      TO_DATE(audit_event_created_at) AS audit_event_day
    FROM {{ ref('gitlab_dotcom_audit_events') }}
    {% if is_incremental() %}
    WHERE audit_event_created_at >= (SELECT MAX(day) from {{ this }})
    {% endif %}
    GROUP BY 1,2

), joined AS (

    SELECT
      days.day,
      days.is_last_day_of_month,
      COUNT(DISTINCT author_id)   AS count_active_users_last_30_days
    FROM days
      LEFT JOIN audit_events
        ON audit_event_day BETWEEN DATEADD(days.day, -30, audit_event_day) AND days.day
    GROUP BY
      days.day,
      days.is_last_day_of_month
    ORDER BY
      days.day

)

SELECT *
FROM joined
