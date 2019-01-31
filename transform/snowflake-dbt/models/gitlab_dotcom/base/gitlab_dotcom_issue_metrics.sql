WITH source AS (

	SELECT *
	FROM raw.gitlab_dotcom.issue_metrics
  WHERE NOT id ilike 'id'

), renamed AS (

    SELECT

      CAST(id as integer)                                     as issue_metrics_id,
      CAST(issue_id as integer)                               as issue_id,
      TRY_CAST(first_mentioned_in_commit_at as timestamp)         as first_mentioned_in_commit_at,
      TRY_CAST(first_associated_with_milestone_at as timestamp)   as first_associated_with_milestone_at,
      TRY_CAST(first_added_to_board_at as timestamp)              as first_added_to_board_at,
      CAST(created_at as timestamp)                           as issue_created_at,
      CAST(updated_at as timestamp)                           as issue_metrics_updated_at


    FROM source


)

SELECT *
FROM renamed