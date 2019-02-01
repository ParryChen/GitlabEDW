WITH source AS (

	SELECT *
	FROM raw.gitlab_dotcom.approver_groups
  WHERE NOT id ilike 'id'
), renamed AS (

    SELECT
      CAST(id as integer)                   as approver_group_id,
      target_type,
      CAST(group_id as integer)             as group_id,
      CAST(created_at as timestamp)         as approver_group_created_at,
      CAST(updated_at as timestamp)         as approver_group_updated_at

    FROM source


)

SELECT *
FROM renamed