WITH source AS (

	SELECT *
	FROM raw.gitlab_dotcom.approvals

), renamed AS (

    SELECT
      ID                                    AS approval_id,
      MERGE_REQUEST_ID                      AS merge_request_id,
      USER_ID                               AS user_id,
      CREATED_AT                            AS approval_created_at,
      UPDATED_AT                            AS approval_updated_at

    FROM source

)

SELECT *
FROM renamed
