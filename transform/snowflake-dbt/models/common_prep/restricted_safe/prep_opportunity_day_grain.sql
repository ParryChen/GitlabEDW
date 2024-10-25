{{
  config(
    tags=['six_hourly']
  )
}}

WITH source AS (
  SELECT *
  FROM {{ ref('prep_opportunity_live') }}
),

dates AS (
  SELECT *
  FROM {{ ref('dim_date') }}
  WHERE date_actual::DATE >= '2020-02-01' -- Restricting snapshot model to only have data from this date forward. More information https://gitlab.com/gitlab-data/analytics/-/issues/14418#note_1134521216
    AND date_actual <= CURRENT_DATE
),


add_day_grain AS (
  SELECT
    dates.date_actual AS snapshot_date,
    dates.date_id     AS snapshot_date_id,
    source.*
  FROM source
  INNER JOIN dates
    ON source.dbt_valid_from::DATE <= dates.date_actual
      AND (source.dbt_valid_to::DATE > dates.date_actual)
)

SELECT *
FROM add_day_grain
