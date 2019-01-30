WITH source AS (

	SELECT *
	FROM raw.gitlab_dotcom.labels

), renamed AS (

    SELECT

      id                                        as label_id,
      title,
      color,
      project_id,
      CAST(group_id as integer)                         as group_id,
      template,
      type,
      TRY_CAST(created_at as timestamp)                       as label_created_at,
      TRY_CAST(updated_at as timestamp)                       as label_updated_at,
      TO_TIMESTAMP(CAST(_updated_at as integer))                  as labels_last_updated_at

    FROM source


)

SELECT *
FROM renamed