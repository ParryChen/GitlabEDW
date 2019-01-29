WITH source AS (

	SELECT *
	FROM raw.gitlab_dotcom.approver_groups
    where ID != 'id'
), renamed AS (

    SELECT
      ID                                    AS approver_group_id,
      TARGET_TYPE                           AS approve_gropup_target_type,
      GROUP_ID                              AS group_id,
      CREATED_AT                            AS approver_group_created_at,
      UPDATED_AT                            AS approver_group_updated_at

    FROM source


)

SELECT *
FROM renamed