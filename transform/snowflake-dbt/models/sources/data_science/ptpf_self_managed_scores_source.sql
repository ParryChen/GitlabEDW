WITH source  AS (

    SELECT
        installation_id             AS  installation_id,
        host_name                   AS host_name,
        dim_crm_account_id          AS dim_crm_account_id,
        match_quality               AS match_quality,
        score_date                  AS score_date,
        score                       AS score,
        decile                      AS decile,
        score_group                 AS score_group,
        insights                    AS insights,
        model_version               AS model_version,
        uploaded_at::TIMESTAMP      AS uploaded_at

    FROM {{ source('data_science', 'ptpf_self_managed_scores') }}

)

SELECT *
FROM source
