create view "eburke_scratch"."historical_sfdc_agent_mapping__dbt_tmp" as (
    WITH source AS (

	SELECT *
	FROM historical.sfdc_agent_mapping

), renamed AS (


	SELECT id as account_owner_id, 
			name as account_owner_name		
	FROM source

)

SELECT *
FROM renamed
  );