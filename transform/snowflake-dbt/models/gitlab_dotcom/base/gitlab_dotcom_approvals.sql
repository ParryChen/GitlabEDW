WITH source AS (

	SELECT *
	FROM raw.gitlab_dotcom.approvals
	WHERE LOWER(id) != 'id'

), renamed AS (

    SELECT
      CAST(id as integer)                    as approval_id,
      cast(merge_request_id as integer)      as merge_request_id,
      CAST(user_id as integer)               as user_id,
      CAST(created_at as timestamp)          as approval_created_at,
      CAST(updated_at as timestamp)          as updated_at_created_at

    FROM source

)

SELECT *
FROM renamed
