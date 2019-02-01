WITH source AS (

	SELECT *
	FROM raw.gitlab_dotcom.labels

), renamed AS (

    SELECT

      CAST(id as integer)                                 as label_id,
      -- title // hidden as contains PII
      LENGTH(title)                                       as title_length,
      color,
      CAST(project_id as integer)                         as project_id,
      CAST(group_id as integer)                           as group_id,
      template,
      type,
      CAST(created_at as timestamp)                       as label_created_at,
      CAST(updated_at as timestamp)                       as label_updated_at,
      TO_TIMESTAMP(CAST(_updated_at as integer))          as labels_last_updated_at

    FROM source


)

SELECT *
FROM renamed