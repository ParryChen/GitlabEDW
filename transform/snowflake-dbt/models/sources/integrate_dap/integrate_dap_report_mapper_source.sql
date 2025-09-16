SELECT *
FROM {{ source('integrate_dap', 'report_mapper') }}
WHERE _fivetran_deleted = FALSE