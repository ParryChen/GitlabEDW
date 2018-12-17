SELECT
 *
FROM raw.version_db.usage_data
WHERE updated_at::DATE >= dateadd(day, -60, CURRENT_DATE)
     AND version NOT LIKE '.*ee'
     AND version NOT LIKE '.*pre'

