SELECT *
FROM raw.version_db.version_checks
WHERE updated_at :: DATE >= dateadd(day, -60, CURRENT_DATE)
      AND gitlab_version !~ '.*ee'
      AND gitlab_version !~ '.*pre'

