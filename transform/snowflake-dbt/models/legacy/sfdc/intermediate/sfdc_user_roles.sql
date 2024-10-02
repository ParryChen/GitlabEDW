{{ config(
    snowflake_warehouse="lab_transforming_xs"
) }}

with base as (

    SELECT * 
    FROM {{ ref('sfdc_user_roles_source') }}

)

SELECT *
FROM base