WITH source AS (

	SELECT *
	FROM raw.gitlab_dotcom.boards

), renamed AS (

    SELECT
      id                                    as board_id,
      project_id,
      created_at                            as board_created_at,
      updated_at                            as board_updated_at,
      milestone_id,
      group_id,
      weight
    FROM source


)

SELECT *
FROM renamed