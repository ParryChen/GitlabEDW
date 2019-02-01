WITH source AS (

	SELECT *
	FROM raw.gitlab_dotcom.issue_assignees
	WHERE LOWER(id) != 'id'

), renamed AS (

    SELECT
      user_id :: integer       as user_id,
      issue_id :: integer      as issue_id

    FROM source


)

SELECT *
FROM renamed