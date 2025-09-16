SELECT *
FROM {{ source('integrate_dap', 'report_lead_status') }}
WHERE _fivetran_deleted = FALSE