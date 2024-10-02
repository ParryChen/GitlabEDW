{{ config(
    snowflake_warehouse="lab_transforming_xs"
) }}

{{
  aws_source_incremental('itorg_3027')
}}
