{{ config(
    snowflake_warehouse="lab_transforming_xs"
) }}

WITH source AS (

    SELECT
        lead_id,
        score_date,
        score,
        decile,
        score_group,
        insights,
        submodel,
        model_version,
        uploaded_at::TIMESTAMP as uploaded_at
    FROM {{ source('data_science', 'ptpl_scores') }}
)

SELECT *
FROM source