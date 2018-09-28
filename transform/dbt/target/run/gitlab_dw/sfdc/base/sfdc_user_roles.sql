create view "eburke_scratch"."sfdc_user_roles__dbt_tmp" as (
    SELECT * FROM sfdc.userrole
  );