{{ config(
    snowflake_warehouse="lab_transforming_l"
) }}

{{
  aws_source_incremental('legacy_gitlab_0347')
}}
