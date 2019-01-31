WITH source AS (

	SELECT *
	FROM raw.gitlab_dotcom.issues

),
private_projects AS (

  select CAST(id as integer) as project_id, 'not-public' as visibility from raw.gitlab_dotcom.projects where visibility_level != '20'

), renamed AS (

    SELECT

      TRY_CAST(id as integer)                                     as issue_id,
      TRY_CAST(author_id as integer)                              as author_id,
      TRY_CAST(project_id as integer)                             as project_id,
      TRY_CAST(milestone_id as integer)                           as milestone_id,
      TRY_CAST(updated_by_id as integer)                          as updated_by_id,
      TRY_CAST(last_edited_by_id as integer)                      as last_edited_by_id,
      TRY_CAST(moved_to_id as integer)                            as moved_to_id,
      TRY_CAST(created_at as timestamp)                           as issue_created_at,
      TRY_CAST(updated_at as timestamp)                           as issue_updated_at,
      TRY_CAST(last_edited_at as timestamp)                       as last_edited_at,
      TRY_CAST(closed_at as timestamp)                            as closed_at,
      CAST(confidential as boolean)                               as confidential,

      CASE
        WHEN confidential ilike 'TRUE' THEN 'confidential issue - content masked'
        WHEN private_projects.visibility = 'not-public' THEN 'private/internal project - content masked'
        ELSE title
      END                                                         as title,

      CASE
        WHEN confidential ilike 'TRUE' THEN 'confidential issue - content masked'
        WHEN private_projects.visibility = 'not-public' THEN 'private/internal project - content masked'
        ELSE description
      END                                                         as description,

      state,
      TRY_CAST(weight as number)                                  as weight,
      TRY_CAST(due_date as date)                                  as due_date,
      TRY_CAST(lock_version as number)                            as lock_version,
      TRY_CAST(time_estimate as number)                           as time_estimate,
      TRY_CAST(discussion_locked as boolean)                      as discussion_locked,
      TO_TIMESTAMP(CAST(_updated_at as integer))                  as issues_last_updated_at

    FROM source left join private_projects using(project_id)


)

SELECT *
FROM renamed