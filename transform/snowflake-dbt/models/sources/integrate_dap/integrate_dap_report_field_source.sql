SELECT *
FROM {{ source('integrate_dap', 'report_field') }}
WHERE _fivetran_deleted = FALSE