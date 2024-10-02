{{ config(
    snowflake_warehouse="lab_transforming_l"
) }}

{{
  aws_source_incremental('services_org_6953')
}}
