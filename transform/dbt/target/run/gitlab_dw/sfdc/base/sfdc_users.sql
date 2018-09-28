create view "eburke_scratch"."sfdc_users__dbt_tmp" as (
    SELECT * FROM sfdc.user
  );