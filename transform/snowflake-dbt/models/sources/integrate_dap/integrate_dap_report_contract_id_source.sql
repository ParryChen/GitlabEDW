SELECT *
FROM {{ source('integrate_dap', 'report_contract_id') }}
WHERE _fivetran_deleted = FALSE