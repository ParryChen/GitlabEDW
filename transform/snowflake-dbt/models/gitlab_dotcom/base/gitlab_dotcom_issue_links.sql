WITH source AS (

	SELECT *
	FROM raw.gitlab_dotcom.issue_links
  WHERE NOT id ilike 'id'
), renamed AS (

    SELECT
      CAST(id as integer)                      as issue_link_id,
      CAST(source_id as integer)               as source_id,
      CAST(target_id as integer)               as target_id,
      CAST(created_at as timestamp)            as issue_link_created_at,
      CAST(updated as timestamp)            as issue_link_updated_at

    FROM source


)

SELECT *
FROM renamed