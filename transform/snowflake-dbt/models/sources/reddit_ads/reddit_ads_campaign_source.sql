{{ config(materialized='view') }}

WITH source AS (
  SELECT *
  FROM {{ source('reddit_ads','campaign') }}
  WHERE _fivetran_deleted = FALSE
  QUALIFY ROW_NUMBER() OVER (PARTITION BY id ORDER BY _fivetran_synced DESC) = 1
),

renamed AS (
  SELECT
    id::VARCHAR                               AS campaign_id,
    account_id::VARCHAR                       AS account_id,
    configured_status::VARCHAR                AS configured_status,
    effective_status::VARCHAR                 AS effective_status,
    funding_instrument_id::VARCHAR            AS funding_instrument_id,
    is_processing::BOOLEAN                    AS is_processing,
    name::VARCHAR                             AS campaign_name,
    objective::VARCHAR                        AS objective,
    _fivetran_synced::TIMESTAMP               AS fivetran_synced_at
  FROM source
)

SELECT * FROM renamed