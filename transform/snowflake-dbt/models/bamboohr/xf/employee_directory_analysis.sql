{{ config({
    "materialized":"table",
    "schema": "analytics"
    })
}}

with employee_directory as (

    SELECT
    {{ dbt_utils.star(from=ref('employee_directory'), except=['last_job_title', 'last_supervisor', 'last_department', 'last_division', 'cost_center', 'location_factor']) }}
    FROM {{ref('employee_directory')}}

), date_details as (

    SELECT * FROM {{ref('date_details')}}

), department_info as (

    SELECT employee_id,
          job_title,
          effective_date,
          department,
          division,
          effective_end_date
    FROM {{ ref ('bamboohr_job_info') }}


), joined as (

    SELECT  date_actual,
            employee_directory.*,
            department_info.job_title,
            department_info.department,
            department_info.division
    FROM date_details
    LEFT JOIN employee_directory
      ON hire_date::date <= date_actual
      AND COALESCE(termination_date::date, CURRENT_DATE) > date_actual
    LEFT JOIN department_info
      ON employee_directory.employee_id = department_info.employee_id
      AND effective_date <= date_actual
      AND COALESCE(effective_end_date::date, CURRENT_DATE) > date_actual
    WHERE employee_directory.employee_id IS NOT NULL

)

SELECT date_actual,
        (first_name ||' '|| last_name) as full_name,
        job_title,
        department,
        division
FROM joined
--
--AND termination_date IS NULL
