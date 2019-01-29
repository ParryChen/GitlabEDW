WITH source AS (

	SELECT *
	FROM raw.gitlab_dotcom.board_labels
    where ID != 'id'
), renamed AS (

    SELECT
      id                                    as board_label_relation_id,
      board_id,
      label_id

    FROM source


)

SELECT *
FROM renamed