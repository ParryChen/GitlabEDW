WITH source AS (

	SELECT *
	FROM raw.gitlab_dotcom.label_links
	WHERE NOT id ilike 'id'

), renamed AS (

    SELECT

      CAST(id as integer)                                     as label_link_id,
      CAST(label_id as integer)                               as label_id,
      CAST(target_id as integer)                              as target_id,
      target_type,
      CAST(created_at as timestamp)                           as label_link_created_at,
      CAST(updated_at as timestamp)                           as label_link_updated_at


    FROM source


)

SELECT *
FROM renamed