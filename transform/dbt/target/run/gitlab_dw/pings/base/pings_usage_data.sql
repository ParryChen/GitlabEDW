create view "eburke_scratch"."pings_usage_data__dbt_tmp" as (
    WITH source as (

    SELECT *
    FROM version.usage_data
)

SELECT *
FROM source
WHERE uuid IS NOT NULL
  );