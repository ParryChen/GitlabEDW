WITH source AS (

	SELECT *
	FROM raw.gitlab_dotcom.issue_assignees
	WHERE LOWER(id) != 'id'

), renamed AS (

    SELECT
      CAST(user_id as integer)      as user_id,
      CAST(issue_id as integer)     as issue_id

    FROM source


)

SELECT *
FROM renamed