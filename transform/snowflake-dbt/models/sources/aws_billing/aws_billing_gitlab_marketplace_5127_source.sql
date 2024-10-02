{{ config(
    snowflake_warehouse="lab_transforming_xs"
) }}

{{
  aws_source_incremental('gitlab_marketplace_5127')
}}
