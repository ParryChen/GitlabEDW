{{ config(
    snowflake_warehouse="lab_transforming_l"
) }}

{{
  aws_source_incremental('dedicated_legacy_0475')
}}
