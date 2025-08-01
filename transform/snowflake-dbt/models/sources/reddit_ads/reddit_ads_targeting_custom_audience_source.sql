{{ config(materialized='view') }}

WITH source AS (
  SELECT *
  FROM {{ source('reddit_ads','targeting_custom_audience') }}
  WHERE _fivetran_deleted = FALSE
  QUALIFY ROW_NUMBER() OVER (PARTITION BY ad_group_id, custom_audience_id ORDER BY _fivetran_synced DESC) = 1
),

renamed AS (
  SELECT
    ad_group_id::VARCHAR                      AS ad_group_id,
    custom_audience_id::VARCHAR               AS custom_audience_id,
    excluded::BOOLEAN                         AS is_excluded,
    _fivetran_synced::TIMESTAMP               AS fivetran_synced_at
  FROM source
)

SELECT * FROM renamed