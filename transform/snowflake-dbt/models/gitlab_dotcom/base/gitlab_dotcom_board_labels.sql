WITH source AS (

	SELECT *
	FROM raw.gitlab_dotcom.board_labels
	WHERE LOWER(id) != 'id'

), renamed AS (

    SELECT
      CAST(id as integer)        as board_label_relation_id,
      CAST(board_id as integer)  as board_id,
      CAST(label_id as integer)  as label_id

    FROM source


)

SELECT *
FROM renamed