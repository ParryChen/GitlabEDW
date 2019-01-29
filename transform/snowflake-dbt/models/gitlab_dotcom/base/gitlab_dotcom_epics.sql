WITH source AS (

	SELECT *
	FROM raw.gitlab_dotcom.epics

), renamed AS (

    SELECT
      id                                          as epic_id,
      TRY_CAST(milestone_id as int)               as milestone_id,
	    group_id,
	    author_id,
	    TRY_CAST(assignee_id as int)                as assignee_id,
	    iid,
	    TRY_CAST(updated_by_id as int)              as updated_by_id,
	    TRY_CAST(last_edited_by_id as int)          as last_edited_by_id,
	    lock_version,
	    TRY_CAST(start_date as date)                as epic_start_date,
	    TRY_CAST(end_date as date)                  as epic_end_date,
      last_edited_at                              as epic_last_edited_at,
      created_at                                  as epic_created_at,
      updated_at                                  as epic_updated_at,
      LENGTH(title)                               as epic_title_length,
      LENGTH(description)                         as epic_description_length,
      TO_TIMESTAMP(cast(_updated_at as int))      as epics_last_updated

    FROM source


)

SELECT *
FROM renamed