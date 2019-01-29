WITH source AS (

	SELECT *
	FROM raw.gitlab_dotcom.boards

), renamed AS (

    SELECT
      ID                                    AS board_id,
      PROJECT_ID                            AS project_id,
      CREATED_AT                            AS board_created_at,
      UPDATED_AT                            AS board_updated_at,
      MILESTONE_ID                          AS milestone_id,
      GROUP_ID                              AS group_id,
      WEIGHT                                AS weight
    FROM source


)

SELECT *
FROM renamed