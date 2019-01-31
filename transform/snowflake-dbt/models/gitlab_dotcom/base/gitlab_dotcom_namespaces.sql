WITH source AS (

	SELECT *
	FROM raw.gitlab_dotcom.namespaces
  WHERE NOT id ilike 'id'

), renamed AS (

    SELECT

      CAST(id as integer)                                     as namespace_id,
      IFF(visibility_level != '20', name, 'private name')             as namespace_name,
      IFF(visibility_level != '20', path, 'private path')             as namespace_path,

      CAST(owner_id as integer)                               as owner_id,
      type,
      IFF(avatar IS NULL, TRUE, FALSE)                             as has_avatar,
      CAST(created_at as timestamp)                          as namespace_created_at,
      CAST(updated_at as timestamp)                          as namespace_updated_at,
      CAST(membership_lock as boolean)                       as membership_lock,
      CAST(request_access_enabled as boolean)                       as request_access_enabled,
      CAST(share_with_group_lock as boolean)                       as share_with_group_lock,
      CASE
        WHEN visibility_level = '20' THEN 'public'
        WHEN visibility_level = '10' THEN 'internal'
        ELSE 'private'
      END                                                   as visibiity_level,
      ldap_sync_status,
      ldap_sync_error,
      TRY_CAST(ldap_sync_last_update_at as timestamp)       as ldap_sync_last_update_at,
      TRY_CAST(ldap_sync_last_successful_update_at as timestamp)       as ldap_sync_last_successful_update_at,
      TRY_CAST(ldap_sync_last_sync_at as timestamp)       as ldap_sync_last_sync_at,
      TRY_CAST(lfs_enabled as boolean) as lfs_enabled,
      TRY_CAST(parent_id as integer)    as parent_id,
      CAST(shared_runners_minutes_limit as number) as shared_runners_minutes_limit,
      TRY_CAST(repository_size_limit as number) as repository_size_limit,
      CAST(require_two_factor_authentication as boolean) as require_two_factor_authentication,
      CAST(two_factor_grace_period as number) as two_factor_grace_period,
      CAST(plan_id as integer) as plan_id,
      TRY_CAST(project_creation_level as integer) as project_creation_level

    FROM source


)

SELECT *
FROM renamed