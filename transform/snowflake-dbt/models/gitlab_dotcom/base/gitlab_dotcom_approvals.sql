WITH source AS (

	SELECT *
	FROM raw.gitlab_dotcom.approvals

), renamed AS (

    SELECT
      id                                    as approval_id,
      merge_request_id,
      user_id,
      created_at                            as approval_created_at,
      updated_at                            as approval_updated_at

    FROM source

)

SELECT *
FROM renamed
