WITH source AS (

	SELECT *
	FROM raw.gitlab_dotcom.users

), renamed AS (

    SELECT

      CAST(id as integer)                                                as user_id,
      TRY_CAST(remember_created_at as timestamp)                         as remember_created_at,
      CAST(sign_in_count as integer)                                     as sign_in_count,
      TRY_CAST(current_sign_in_at as timestamp)                          as current_sign_in_at,
      TRY_CAST(last_sign_in_at as timestamp)                             as last_sign_in_at,
      -- current_sign_in_ip   // hidden for privacy
      -- last_sign_in_ip   // hidden for privacy
      CAST(created_at as timestamp)                                      as user_created_at,
      CAST(updated_at as timestamp)                                      as user_updated_at,
      CAST(admin as boolean)                                             as admin,
      CAST(projects_limit as integer)                                    as projects_limit,
      CAST(failed_attempts as integer)                                   as failed_attempts,
      TRY_CAST(locked_at as timestamp)                                   as locked_at,
      IFF(locked_at = 'nan', FALSE, TRUE)                                as user_locked,
      CAST(can_create_group as boolean)                                  as can_create_group,
      CAST(can_create_team as boolean)                                   as can_create_team,
      state,
      CAST(color_scheme_id as integer)                                   as color_scheme_id,
      TRY_CAST(password_expires_at as timestamp)                         as password_expires_at,
      TRY_CAST(created_by_id as integer)                                 as created_by_id,
      TRY_CAST(last_credential_check_at as timestamp)                    as last_credential_check_at,
      IFF(avatar = 'nan', FALSE, TRUE)                                   as has_avatar,
      TRY_CAST(confirmed_at as timestamp)                                as confirmed_at,
      TRY_CAST(confirmation_sent_at as timestamp)                        as confirmation_sent_at,
      -- unconfirmed_email // hidden for privacy
      CAST(hide_no_ssh_key as boolean)                                   as hide_no_ssh_key,
      -- website_url // hidden for privacy
      TRY_CAST(admin_email_unsubscribed_at as timestamp)                 as admin_email_unsubscribed_at,
      -- notification_email // hidden for privacy
      TRY_CAST(hide_no_password as boolean)                              as hide_no_password,
      TRY_CAST(password_automatically_set as boolean)                    as password_automatically_set,
      IFF(location = 'nan', NULL, location)                              as location,
      -- public_email // hidden for privacy
      TRY_CAST(dashboard as integer)                                     as dashboard,
      TRY_CAST(consumed_timestep as integer)                             as consumed_timestep,
      TRY_CAST(layout as integer)                                        as layout,
      CAST(hide_project_limit as boolean)                                as hide_project_limit,
      -- note // hidden for privacy
      TRY_CAST(otp_grace_period_started_at as timestamp)                 as otp_grace_period_started_at,
      CAST(external as boolean)                                          as external_user,
      -- organization // hidden for privacy
      CAST(auditor as boolean)                                           as auditor,
      CAST(require_two_factor_authentication_from_group as boolean)      as require_two_factor_authentication_from_group,
      CAST(two_factor_grace_period as integer)                           as two_factor_grace_period,
      TRY_CAST(ghost as boolean)                                         as ghost,
      TRY_CAST(last_activity_on as timestamp)                            as last_activity_on,
      TRY_CAST(notified_of_own_activity as boolean)                      as notified_of_own_activity,
      TRY_CAST(support_bot as boolean)                                   as support_bot,
      IFF(preferred_language != 'nan', preferred_language, NULL)         as preferred_language,
      TRY_CAST(theme_id as integer)                                      as theme_id,
      TO_TIMESTAMP(cast(_updated_at as int))                             as projects_last_updated


    FROM source


)

SELECT *
FROM renamed