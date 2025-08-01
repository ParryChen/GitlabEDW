{{ config(materialized='view') }}

WITH source AS (
  SELECT *
  FROM {{ source('reddit_ads','custom_audience_history') }}
  WHERE _fivetran_deleted = FALSE
  QUALIFY ROW_NUMBER() OVER (PARTITION BY id ORDER BY _fivetran_synced DESC) = 1
),

renamed AS (
  SELECT
    id::VARCHAR                               AS custom_audience_id,
    account_id::VARCHAR                       AS account_id,
    created_at::TIMESTAMP                     AS created_at,
    customer_list_config_external_id::VARCHAR AS customer_list_config_external_id,
    customer_list_config_origin::VARCHAR      AS customer_list_config_origin,
    engagement_audience_configlookback_window_days::NUMBER AS engagement_audience_configlookback_window_days,
    lookalike_configsource_audience_id::VARCHAR AS lookalike_configsource_audience_id,
    name::VARCHAR                             AS custom_audience_name,
    pixel_audience_configlookback_window_days::VARCHAR AS pixel_audience_configlookback_window_days,
    size_range_lower::NUMBER                  AS size_range_lower,
    size_range_upper::NUMBER                  AS size_range_upper,
    status::VARCHAR                           AS status,
    type::VARCHAR                             AS custom_audience_type,
    updated_at::TIMESTAMP                     AS updated_at,
    _fivetran_synced::TIMESTAMP               AS fivetran_synced_at
  FROM source
)

SELECT * FROM renamed