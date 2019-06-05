WITH source AS (

	SELECT *
  FROM {{ source('gitlab_dotcom', 'merge_request_metrics') }}


), renamed AS (

    SELECT

      id :: integer                                              as merge_request_metric_id,
      merge_request_id :: integer                                as merge_request_id,

      latest_build_started_at :: timestamp                       as latest_build_started_at,
      latest_build_finished_at :: timestamp                      as latest_build_finished_at,
      first_deployed_to_production_at :: timestamp               as first_deployed_to_production_at,
      merged_at :: timestamp                                     as merged_at,
      created_at :: timestamp                                    as merge_request_metric_created_at,
      updated_at :: timestamp                                    as merge_request_metric_updated_at,
      latest_closed_at :: timestamp                              as latest_closed_at,

      pipeline_id :: integer                                     as pipeline_id,
      merged_by_id :: integer                                    as merged_by_id,
      latest_closed_by_id :: integer                             as latest_closed_by_id

    FROM source


)

SELECT DISTINCT *
FROM renamed
