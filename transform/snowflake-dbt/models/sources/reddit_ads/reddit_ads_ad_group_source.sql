{{ config(materialized='view') }}

WITH source AS (
  SELECT *
  FROM {{ source('reddit_ads','ad_group') }}
  WHERE _fivetran_deleted = FALSE
  QUALIFY ROW_NUMBER() OVER (PARTITION BY account_id, id ORDER BY _fivetran_synced DESC) = 1
),

renamed AS (
  SELECT
    account_id::VARCHAR                       AS account_id,
    id::VARCHAR                               AS ad_group_id,
    bid_strategy::VARCHAR                     AS bid_strategy,
    bid_value::NUMBER                         AS bid_value,
    campaign_id::VARCHAR                      AS campaign_id,
    configured_status::VARCHAR                AS configured_status,
    effective_status::VARCHAR                 AS effective_status,
    end_time::TIMESTAMP                       AS end_time,
    goal_type::VARCHAR                        AS goal_type,
    goal_value::NUMBER                        AS goal_value,
    is_processing::BOOLEAN                    AS is_processing,
    name::VARCHAR                             AS ad_group_name,
    optimization_strategy_type::VARCHAR       AS optimization_strategy_type,
    start_time::TIMESTAMP                     AS start_time,
    expand_targeting::BOOLEAN                 AS expand_targeting,
    _fivetran_synced::TIMESTAMP               AS fivetran_synced_at
  FROM source
)

SELECT * FROM renamed