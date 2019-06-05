WITH source AS (

	SELECT *
  FROM {{ source('gitlab_dotcom', 'issue_metrics') }}

), renamed AS (

    SELECT

      id :: integer                                               as issue_metric_id,
      issue_id :: integer                                         as issue_id,
      first_mentioned_in_commit_at::date                          as first_mentioned_in_commit_at,
      first_associated_with_milestone_at::date                    as first_associated_with_milestone_at,
      first_added_to_board_at::date                               as first_added_to_board_at,
      created_at :: timestamp                                     as issue_metric_created_at,
      updated_at :: timestamp                                     as issue_metric_updated_at


    FROM source


)

SELECT DISTINCT *
FROM renamed