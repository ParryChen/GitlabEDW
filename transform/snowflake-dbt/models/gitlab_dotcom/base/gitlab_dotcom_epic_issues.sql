WITH source AS (

	SELECT *
	FROM raw.gitlab_dotcom.epic_issues
    where ID != 'id'
), renamed AS (

    SELECT
      ID                                    AS epic_issues_relation_id,
      EPIC_ID                               AS epic_id,
      ISSUE_ID                              AS issue_id,
      RELATIVE_POSITION                     AS epic_issue_relative_position

    FROM source


)

SELECT *
FROM renamed