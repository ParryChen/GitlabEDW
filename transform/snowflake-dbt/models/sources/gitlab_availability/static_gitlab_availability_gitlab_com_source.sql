{{ config(
    materialized="view"
    )
}}

SELECT
  availability_percentage::NUMBER(5, 4) AS availability_percentage,
  availability_date::DATE               AS availability_date,
  tenant::VARCHAR                       AS tenant
FROM {{ source('gitlab_availability_static', 'gitlab_com') }}
