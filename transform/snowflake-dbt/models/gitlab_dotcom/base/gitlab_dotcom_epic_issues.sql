WITH source AS (

	SELECT *
	FROM raw.gitlab_dotcom.epic_issues
  WHERE NOT id ilike 'id'

), renamed AS (

    SELECT
      CAST(id as integer)                      as epic_issues_relation_id,
      CAST(epic_id as integer)                 as epic_id,
      CAST(issue_id as integer)                as issue_id,
      CAST(relative_position as integer)       as epic_issue_relative_position

    FROM source


)

SELECT *
FROM renamed