{{ config({
    "schema": "analytics"
    })
}}

WITH source AS (

  SELECT *
  FROM {{ ref('bamboohr_custom_bonus') }}

), employee_directory_analysis AS (

  SELECT *
  FROM {{ ref('employee_directory_analysis') }}

), filtered AS (

  SELECT employee_id, bonus_id, bonus_date
  FROM source
  WHERE bonus_type = 'Discretionary Bonus'

), joined AS (

  SELECT *
  FROM filtered
  LEFT JOIN employee_directory_analysis
  ON employee_directory_analysis.employee_id = filtered.employee_id

)

SELECT *
FROM joined
