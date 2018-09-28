create view "eburke_scratch"."historical_iacv_goal__dbt_tmp" as (
    WITH source AS (

	SELECT *
	FROM historical.iacv_monthly_goals

), renamed AS (


	SELECT iacv_goal,
			date as date_day		
	FROM source

)

SELECT *
FROM renamed
  );