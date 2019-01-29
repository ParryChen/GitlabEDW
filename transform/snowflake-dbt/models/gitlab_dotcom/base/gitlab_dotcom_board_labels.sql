WITH source AS (

	SELECT *
	FROM raw.gitlab_dotcom.board_labels
    where ID != 'id'
), renamed AS (

    SELECT
      ID                                    AS board_label_relation_id,
      BOARD_ID                              AS board_id,
      LABEL_ID                              AS label_id

    FROM source


)

SELECT *
FROM renamed