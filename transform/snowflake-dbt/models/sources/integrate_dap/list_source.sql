{{ config(materialized='view') }}

SELECT *
FROM {{ source('integrate_dap', 'list') }}
WHERE _fivetran_deleted = FALSE