SELECT *
FROM {{ source('integrate_dap', 'report_campaign_status') }}
WHERE _fivetran_deleted = FALSE