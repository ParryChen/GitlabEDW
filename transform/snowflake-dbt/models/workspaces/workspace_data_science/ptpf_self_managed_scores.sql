WITH source AS (

    SELECT *
    FROM {{ ref('ptpf_self_managed_scores_source') }}

)

SELECT *
FROM source