{{ sfdc_account_fields('live') }}

{{ dbt_audit(
    cte_ref="final",
    created_by="@msendal",
    updated_by="@annie-analyst",
    created_date="2020-06-01",
    updated_date="2025-02-06"
) }}
