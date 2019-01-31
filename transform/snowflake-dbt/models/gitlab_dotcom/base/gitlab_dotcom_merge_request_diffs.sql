WITH source AS (

	SELECT *
	FROM raw.gitlab_dotcom.merge_request_diffs


), renamed AS (

    SELECT

      CAST(id as integer)                              as merge_request_diff_id,
      state,
      CAST(merge_request_id as integer)                as merge_request_id,
      real_size,
      TRY_CAST(commits_count as integer)               as commits_count,
      TRY_CAST(created_at as timestamp)                  as merge_request_diff_created_at,
      TRY_CAST(updated_at as timestamp)                as merge_request_diff_updated_at,
      TO_TIMESTAMP(CAST(_updated_at as integer))       as merge_request_diffs_last_updated_at

    FROM source


)

SELECT *
FROM renamed