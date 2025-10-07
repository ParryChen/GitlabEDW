WITH epics AS (
  SELECT *
  FROM {{ ref('gitlab_dotcom_epics_source') }}
)

SELECT 
  epic_id,
  legacy_epic_id
FROM epics 