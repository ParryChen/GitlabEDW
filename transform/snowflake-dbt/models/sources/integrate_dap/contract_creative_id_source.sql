{{ config(materialized='view') }}

SELECT *
FROM {{ source('integrate_dap', 'contract_creative_id') }}
WHERE _fivetran_deleted = FALSE