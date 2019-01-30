WITH source AS (

	SELECT *
	FROM raw.gitlab_dotcom.label_links

), renamed AS (

    SELECT

      TRY_CAST(id as integer)                                     as label_link_id,
      TRY_CAST(label_id as integer)                               as label_id,
      TRY_CAST(target_id as integer)                              as target_id,
      target_type,
      TRY_CAST(created_at as timestamp)                           as label_link_created_at,
      TRY_CAST(updated_at as timestamp)                           as label_link_updated_at


    FROM source


)

SELECT *
FROM renamed