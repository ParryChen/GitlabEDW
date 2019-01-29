WITH source AS (

	SELECT *
	FROM raw.gitlab_dotcom.approver_groups
    where ID != 'id'
), renamed AS (

    SELECT
      id                                    as approver_group_id,
      target_type                           as approve_gropup_target_type,
      group_id,
      created_at                            as approver_group_created_at,
      updated_at                            as approver_group_updated_at

    FROM source


)

SELECT *
FROM renamed