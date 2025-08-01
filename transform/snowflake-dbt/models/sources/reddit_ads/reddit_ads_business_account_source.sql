{{ config(materialized='view') }}

WITH source AS (
  SELECT *
  FROM {{ source('reddit_ads','business_account') }}
  WHERE _fivetran_deleted = FALSE
  QUALIFY ROW_NUMBER() OVER (PARTITION BY id ORDER BY _fivetran_synced DESC) = 1
),

renamed AS (
  SELECT
    id::VARCHAR                               AS business_account_id,
    name::VARCHAR                             AS business_account_name,
    attribution_type::VARCHAR                 AS attribution_type,
    click_attribution_window::VARCHAR         AS click_attribution_window,
    created_at::TIMESTAMP                     AS created_at,
    currency::VARCHAR                         AS currency,
    time_zone_id::VARCHAR                     AS time_zone_id,
    view_attribution_window::VARCHAR          AS view_attribution_window,
    business_id::VARCHAR                      AS business_id,
    type::VARCHAR                             AS business_account_type,
    admin_approval::VARCHAR                   AS admin_approval,
    suspension_reason::VARCHAR                AS suspension_reason,
    modified_at::TIMESTAMP                    AS modified_at,
    _fivetran_synced::TIMESTAMP               AS fivetran_synced_at
  FROM source
)

SELECT * FROM renamed