WITH source AS (
  SELECT *
  FROM {{ ref('prep_opportunity_live') }}
),

dates AS (
  SELECT *
  FROM {{ ref('dim_date') }}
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
