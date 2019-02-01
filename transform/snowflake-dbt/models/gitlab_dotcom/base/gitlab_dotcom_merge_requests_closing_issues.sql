WITH source AS (

	SELECT *
	FROM raw.gitlab_dotcom.merge_requests_closing_issues
  WHERE LOWER(merge_request_id) != 'merge_request_id'
), renamed AS (

    SELECT

      CAST(merge_request_id as integer)        as merge_request_id,
      CAST(issue_id as integer)                as issue_id,
      CAST(created_at as timestamp)            as merge_request_closing_issue_created_at,
      CAST(updated_at as timestamp)            as merge_request_closing_issue_updated_at

    FROM source


)

SELECT *
FROM renamed
