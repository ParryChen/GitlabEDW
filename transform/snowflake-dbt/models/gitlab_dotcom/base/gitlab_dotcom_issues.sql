{%set data_maps = [
                      {  'original_name': 'id',
                         'dtype': 'integer',
                         'target_name': 'issue_id',
                         'cast_type': 'hard'},

                      {  'original_name':'author_id',
                         'dtype': 'integer',
                         'target_name': 'author_id',
                         'cast_type': 'hard'},

                      {  'original_name': 'project_id',
                         'dtype': 'integer',
                         'target_name': 'project_id',
                         'cast_type': 'hard'},

                      {  'original_name': 'milestone_id',
                         'dtype': 'integer',
                         'target_name': 'milestone_id',
                         'cast_type': 'soft'},

                      {  'original_name':'updated_by_id',
                         'dtype': 'integer',
                         'target_name': 'updated_by_id',
                         'cast_type': 'soft'},

                      {  'original_name': 'last_edited_by_id',
                         'dtype': 'integer',
                         'target_name': 'last_edited_by_id',
                         'cast_type': 'soft'},

                      {  'original_name': 'moved_to_id',
                         'dtype': 'integer',
                         'target_name': 'moved_to_id',
                         'cast_type': 'soft'},

                      {   'original_name': 'created_at',
                          'dtype': 'timestamp',
                          'target_name': 'issue_created_at',
                          'cast_type': 'hard'},

                      {   'original_name': 'updated_at',
                          'dtype': 'timestamp',
                          'target_name': 'issue_updated_at',
                          'cast_type': 'hard'},

                      {   'original_name': 'last_edited_at',
                          'dtype': 'timestamp',
                          'target_name': 'issue_last_edited_at',
                          'cast_type': 'soft'},

                      {   'original_name': 'closed_at',
                          'dtype': 'timestamp',
                          'target_name': 'issue_closed_at',
                          'cast_type': 'soft'},

                      {   'original_name': 'confidential',
                          'dtype': 'boolean',
                          'target_name': 'confidential',
                          'cast_type': 'hard'},

                      {   'original_name': 'state',
                          'dtype': 'text',
                          'target_name': 'state',
                          'cast_type': 'hard'},

                      {   'original_name': 'weight',
                          'dtype': 'integer',
                          'target_name': 'weight',
                          'cast_type': 'soft'},

                      {   'original_name': 'due_date',
                          'dtype': 'date',
                          'target_name': 'issue_due_date',
                          'cast_type': 'soft'},

                      {   'original_name': 'lock_version',
                          'dtype': 'integer',
                          'target_name': 'lock_version',
                          'cast_type': 'soft'},

                      {   'original_name': 'time_estimate',
                          'dtype': 'integer',
                          'target_name': 'time_estimate',
                          'cast_type': 'soft'},

                      {   'original_name': 'discussion_locked',
                          'dtype': 'boolean',
                          'target_name': 'discussion_locked',
                          'cast_type': 'soft'}
                  ]
%}



WITH source AS (

	SELECT *
	FROM raw.gitlab_dotcom.issues

),
private_projects AS (

  select
    id :: integer as project_id,
    'not-public' as visibility
  FROM
    raw.gitlab_dotcom.projects

  WHERE visibility_level != '20'

), renamed AS (

    SELECT

      {{mask_issue_content(title)}},
      {{mask_issue_content(description)}},
      TO_TIMESTAMP(CAST(_updated_at as integer))                  as issues_last_updated_at,
      {{cast_data_types(data_maps)}}

    FROM source left join private_projects using(project_id)


)

SELECT *
FROM renamed