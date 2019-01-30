WITH source AS (

	SELECT *
	FROM raw.gitlab_dotcom.issue_assignees
    WHERE user_id != 'user_id'
), renamed AS (

    SELECT
      user_id,
      issue_id

    FROM source


)

SELECT *
FROM renamed