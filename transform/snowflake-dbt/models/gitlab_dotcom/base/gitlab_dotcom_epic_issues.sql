WITH source AS (

	SELECT *
	FROM raw.gitlab_dotcom.epic_issues
    where ID != 'id'
), renamed AS (

    SELECT
      id                                    as epic_issues_relation_id,
      epic_id,
      issue_id,
      relative_position                     as epic_issue_relative_position

    FROM source


)

SELECT *
FROM renamed