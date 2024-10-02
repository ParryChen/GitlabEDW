{{ config(
    tags=["mnpi_exception"],
      snowflake_warehouse="lab_transforming_xs"
) }}

SELECT *
FROM {{ ref('prep_sales_funnel_kpi') }}
