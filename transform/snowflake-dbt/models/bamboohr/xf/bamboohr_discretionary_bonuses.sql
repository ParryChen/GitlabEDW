{{ config({
    "schema": "analytics"
    })
}}

with source as (

  SELECT *
  FROM {{ ref('bamboohr_custom_bonus') }}

), filtered as (

  SELECT bonus_id, bonus_date
  FROM source
  WHERE bonus_type = 'Discretionary Bonus'

)

SELECT *
FROM filtered
