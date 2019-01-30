WITH source AS (

	SELECT *
	FROM raw.gitlab_dotcom.issue_links
    WHERE id != 'id'
), renamed AS (

    SELECT
      id                    as issue_link_id,
      source_id,
      target_id,
      created_at            as issue_link_created_at,
      updated_at            as issue_link_updated_at

    FROM source


)

SELECT *
FROM renamed