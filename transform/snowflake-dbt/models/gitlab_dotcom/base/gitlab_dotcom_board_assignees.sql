WITH source AS (

	SELECT *
	FROM raw.gitlab_dotcom.board_assignees
    where ID != 'id'
), renamed AS (

    SELECT
      ID                                    AS board_assignee_relation_id,
      BOARD_ID                              AS board_id,
      ASSIGNEE_ID                           AS board_assignee_id

    FROM source


)

SELECT *
FROM renamed