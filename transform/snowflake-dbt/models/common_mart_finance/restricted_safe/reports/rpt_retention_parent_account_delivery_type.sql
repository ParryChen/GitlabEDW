{{ config(
    snowflake_warehouse="lab_transforming_xs"
) }}

{{ rpt_retention(['dim_parent_crm_account_id', 'product_delivery_type']) }}
