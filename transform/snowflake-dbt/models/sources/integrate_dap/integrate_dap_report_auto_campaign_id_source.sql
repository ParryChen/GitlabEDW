SELECT *
FROM {{ source('integrate_dap', 'report_auto_campaign_id') }}
WHERE _fivetran_deleted = FALSE