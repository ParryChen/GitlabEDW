WITH source AS (

	SELECT *
	FROM raw.gitlab_dotcom.licenses
	WHERE id != 'id'

), renamed AS (

    SELECT

      CAST(id as integer)                                     as license_id,
      TRY_CAST(created_at as timestamp)                       as license_created_at,
      TRY_CAST(updated_at as timestamp)                       as license_updated_at

    FROM source


)

SELECT *
FROM renamed