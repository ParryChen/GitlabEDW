{{ config(
    snowflake_warehouse="lab_transforming_l"
) }}

{{
  aws_source_incremental('gitlab_marketplace_5127')
}}
