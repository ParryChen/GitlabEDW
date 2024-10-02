{{ config(
    snowflake_warehouse="lab_transforming_l"
) }}

WITH source AS (

	SELECT *
	FROM {{ ref('ga360_session_custom_dimension_source') }}

)

SELECT *
FROM source
