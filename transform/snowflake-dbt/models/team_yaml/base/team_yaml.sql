{{ config({
    "schema": "analytics",
    "post-hook": "grant select on {{this}} to role reporter"
    })
}}

WITH source AS (

    SELECT *
    FROM {{ ref('team_yaml_historical') }}
    ORDER BY snapshot_date DESC
    LIMIT 1

)

SELECT *
FROM source