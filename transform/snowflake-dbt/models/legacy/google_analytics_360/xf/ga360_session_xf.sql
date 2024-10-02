{{ config(
    snowflake_warehouse="lab_transforming_xs"
) }}

WITH sessions AS (

	SELECT *
	FROM {{ ref('ga360_session') }}

)

SELECT *
FROM sessions
