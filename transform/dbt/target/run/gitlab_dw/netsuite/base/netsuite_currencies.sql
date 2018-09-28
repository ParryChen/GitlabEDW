create view "eburke_scratch"."netsuite_currencies__dbt_tmp" as (
    

with base as (
	
		SELECT *
		FROM netsuite.currencies

), renamed as (

		SELECT internal_id as currency_id,
          name as currency_name,
          symbol as currency_symbol,
          exchange_rate --to the US Dollar
		FROM base

)

SELECT *
FROM renamed
  );