{{ config(materialized='view') }}

SELECT *
FROM {{ source('integrate_dap', 'contract') }}
WHERE _fivetran_deleted = FALSE