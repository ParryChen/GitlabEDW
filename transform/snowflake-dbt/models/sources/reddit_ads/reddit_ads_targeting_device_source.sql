{{ config(materialized='view') }}

WITH source AS (
  SELECT *
  FROM {{ source('reddit_ads','targeting_device') }}
  WHERE _fivetran_deleted = FALSE
  QUALIFY ROW_NUMBER() OVER (PARTITION BY _fivetran_id ORDER BY _fivetran_synced DESC) = 1
),

renamed AS (
  SELECT
    _fivetran_id::VARCHAR                     AS fivetran_id,
    ad_group_id::VARCHAR                      AS ad_group_id,
    label_map::VARIANT                        AS label_map,
    max_version::VARCHAR                      AS max_version,
    min_version::VARCHAR                      AS min_version,
    os::VARCHAR                               AS operating_system,
    type::VARCHAR                             AS device_type,
    _fivetran_synced::TIMESTAMP               AS fivetran_synced_at
  FROM source
)

SELECT * FROM renamed