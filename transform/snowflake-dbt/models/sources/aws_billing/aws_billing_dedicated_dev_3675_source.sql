{{ config(
    snowflake_warehouse="lab_transforming_l"
) }}

{{
  aws_source_incremental('dedicated_dev_3675')
}}
