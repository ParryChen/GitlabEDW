WITH source AS (

	SELECT *
	FROM raw.gitlab_dotcom.board_assignees
	WHERE LOWER(id) != 'id'

), renamed AS (

    SELECT
      CAST(id as integer)            as board_assignee_relation_id,
      CAST(board_id as integer)      as board_id,
      CAST(assignee_id as integer)   as board_assignee_id

    FROM source


)

SELECT *
FROM renamed