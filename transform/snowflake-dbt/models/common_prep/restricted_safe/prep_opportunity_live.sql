{{
  config(
    tags=['six_hourly']
  )
}}

WITH source AS (
  SELECT *
  FROM {{ ref('prep_sfdc_opportunity_calcs') }}
),


join_live AS (
  SELECT
    source.*,
    live.close_date         AS close_date_live,
    live.order_type_stamped AS live_order_type_stamped
  FROM source
  INNER JOIN source AS live
    ON source.opportunity_id = live.opportunity_id
      AND live.dbt_valid_to = {{ var('tomorrow') }}

)

SELECT *
FROM join_live
