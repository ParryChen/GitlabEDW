WITH source AS (

	SELECT *
	FROM raw.gitlab_dotcom.board_assignees
    where ID != 'id'
), renamed AS (

    SELECT
      id                                    as board_assignee_relation_id,
      board_id,
      assignee_id                           as board_assignee_id

    FROM source


)

SELECT *
FROM renamed