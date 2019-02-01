WITH source AS (

	SELECT *
	FROM raw.gitlab_dotcom.notification_settings
	WHERE LOWER(id) != 'id'

), renamed AS (

    SELECT

      id :: integer                                     as notification_settings_id,
      user_id :: integer                                as user_id,
      TRY_CAST(source_id as integer)                    as source_id,
      TRY_CAST(source_type as integer)                  as source_type,
      level :: integer                                  as settings_level,
      created_at :: timestamp                           as notification_settings_created_at,
      updated_at :: timestamp                           as notification_settings_updated_at,

      TRY_CAST(new_note as boolean)                     as new_note,
      TRY_CAST(new_issue as boolean)                    as new_issue,
      TRY_CAST(reopen_issue as boolean)                 as reopen_issue,
      TRY_CAST(close_issue as boolean)                  as close_issue,
      TRY_CAST(reassign_issue as boolean)               as reassign_issue,
      TRY_CAST(new_merge_request as boolean)            as new_merge_request,
      TRY_CAST(reopen_merge_request as boolean)         as reopen_merge_request,
      TRY_CAST(close_merge_request as boolean)          as close_merge_request,
      TRY_CAST(reassign_merge_request as boolean)       as reassign_merge_request,
      TRY_CAST(merge_merge_request as boolean)          as merge_merge_request,
      TRY_CAST(failed_pipeline as boolean)              as failed_pipeline,
      TRY_CAST(success_pipeline as boolean)             as success_pipeline


    FROM source


)

SELECT *
FROM renamed