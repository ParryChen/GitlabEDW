{{ config(materialized='view') }}

WITH source AS (
  SELECT *
  FROM {{ source('reddit_ads','ad') }}
  WHERE _fivetran_deleted = FALSE
  QUALIFY ROW_NUMBER() OVER (PARTITION BY id ORDER BY _fivetran_synced DESC) = 1
),

renamed AS (
  SELECT
    id::VARCHAR                               AS ad_id,
    account_id::VARCHAR                       AS account_id,
    ad_group_id::VARCHAR                      AS ad_group_id,
    campaign_id::VARCHAR                      AS campaign_id,
    click_url::VARCHAR                        AS click_url,
    configured_status::VARCHAR                AS configured_status,
    effective_status::VARCHAR                 AS effective_status,
    is_processing::BOOLEAN                    AS is_processing,
    name::VARCHAR                             AS ad_name,
    post_id::VARCHAR                          AS post_id,
    post_url::VARCHAR                         AS post_url,
    preview_expiry::VARCHAR                   AS preview_expiry,
    preview_url::VARCHAR                      AS preview_url,
    rejection_reason::VARCHAR                 AS rejection_reason,
    search_term::VARCHAR                      AS search_term,
    _fivetran_synced::TIMESTAMP               AS fivetran_synced_at
  FROM source
)

SELECT * FROM renamed