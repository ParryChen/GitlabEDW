{{ config(materialized='view') }}

WITH source AS (
  SELECT *
  FROM {{ source('reddit_ads','geolocation') }}
  WHERE _fivetran_deleted = FALSE
  QUALIFY ROW_NUMBER() OVER (PARTITION BY id ORDER BY _fivetran_synced DESC) = 1
),

renamed AS (
  SELECT
    id::VARCHAR                               AS geolocation_id,
    country::VARCHAR                          AS country,
    dma::NUMBER                               AS dma,
    name::VARCHAR                             AS geolocation_name,
    postal_code::VARCHAR                      AS postal_code,
    region::VARCHAR                           AS region,
    _fivetran_synced::TIMESTAMP               AS fivetran_synced_at
  FROM source
)

SELECT * FROM renamed