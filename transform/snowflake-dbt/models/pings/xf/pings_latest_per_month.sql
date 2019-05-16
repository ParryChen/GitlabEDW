{{ config({
    "schema": "analytics",
    })
}}

WITH pings_version_checks AS (

	SELECT * FROM {{ ref('pings_version_checks') }}
)

ranked AS (
  SELECT
    *,
    ROW_NUMBER() OVER (
      PARTITION BY
        host_id,
        DATE_TRUNC('month', created_at)
      ORDER BY created_at DESC
    ) AS row_number
  FROM pings_version_checks
)

SELECT *
FROM ranked
WHERE row_number = 1
