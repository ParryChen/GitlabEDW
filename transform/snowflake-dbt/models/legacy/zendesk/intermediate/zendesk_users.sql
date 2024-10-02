{{config({
    "schema": "legacy",
      "snowflake_warehouse": "lab_transforming_xs"
  })
}}

WITH source AS (

    SELECT *
    FROM {{ ref('zendesk_users_source') }}
)

SELECT *
FROM source
