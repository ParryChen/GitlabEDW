create view "eburke_scratch"."pings_last_60_usage_pings__dbt_tmp" as (
    SELECT
 *
FROM version.usage_data
WHERE updated_at :: DATE >= (now() - '60 days' :: INTERVAL)
     AND version !~ '.*ee'
     AND version !~ '.*pre'
  );