SELECT *
FROM {{ source('integrate_dap', 'report') }}
WHERE _fivetran_deleted = FALSE