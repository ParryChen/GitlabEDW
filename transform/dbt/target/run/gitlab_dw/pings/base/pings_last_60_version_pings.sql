create view "eburke_scratch"."pings_last_60_version_pings__dbt_tmp" as (
    SELECT *
FROM version.version_checks
WHERE updated_at :: DATE >= (now() - '60 days' :: INTERVAL)
      AND gitlab_version !~ '.*ee'
      AND gitlab_version !~ '.*pre'
  );