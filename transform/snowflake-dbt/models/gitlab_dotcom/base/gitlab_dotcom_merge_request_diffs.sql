WITH source AS (

	SELECT *
  FROM {{ source('gitlab_dotcom', 'merge_request_diffs') }}


), renamed AS (

    SELECT

      id :: integer                                 as merge_request_diff_id,
      base_commit_sha,
      head_commit_sha,
      start_commit_sha,
      state                                         as merge_request_diff_status,
      merge_request_id :: integer                   as merge_request_id,
      real_size                                     as merge_request_real_size,
      commits_count :: integer                      as commits_count,
      created_at :: timestamp                       as merge_request_diff_created_at,
      updated_at :: timestamp                       as merge_request_diff_updated_at

    FROM source


)

SELECT DISTINCT *
FROM renamed