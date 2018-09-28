create  table
    "eburke_scratch"."dim_opportunitystage__dbt_tmp"
  as (
    

WITH stages AS (
  SELECT * FROM "eburke_scratch"."sfdc_opportunitystage"
)

SELECT
    *
FROM stages
  );