{%set data_maps = [
                      {  'original_name': 'id',
                         'dtype': 'integer',
                         'target_name': 'epic_id',
                         'cast_type': 'hard'},

                      {  'original_name':'milestone_id',
                         'dtype': 'integer',
                         'target_name': 'milestone_id',
                         'cast_type': 'soft'},

                      {  'original_name':'group_id',
                         'dtype': 'integer',
                         'target_name': 'group_id',
                         'cast_type': 'soft'},

                      {  'original_name':'author_id',
                         'dtype': 'integer',
                         'target_name': 'author_id',
                         'cast_type': 'soft'},

                      {  'original_name':'assignee_id',
                         'dtype': 'integer',
                         'target_name': 'assignee_id',
                         'cast_type': 'soft'},

                      {  'original_name':'iid',
                         'dtype': 'integer',
                         'target_name': 'iid',
                         'cast_type': 'soft'},

                      {  'original_name':'updated_by_id',
                         'dtype': 'integer',
                         'target_name': 'updated_by_id',
                         'cast_type': 'soft'},

                      {  'original_name':'last_edited_by_id',
                         'dtype': 'integer',
                         'target_name': 'last_edited_by_id',
                         'cast_type': 'soft'},

                      {  'original_name':'lock_version',
                         'dtype': 'integer',
                         'target_name': 'lock_version',
                         'cast_type': 'soft'},

                      {  'original_name':'start_date',
                         'dtype': 'date',
                         'target_name': 'epic_start_date',
                         'cast_type': 'soft'},

                      {  'original_name':'end_date',
                         'dtype': 'date',
                         'target_name': 'epic_end_date',
                         'cast_type': 'soft'},

                      {  'original_name':'last_edited_at',
                         'dtype': 'timestamp',
                         'target_name': 'epic_last_edited_at',
                         'cast_type': 'soft'},

                      {  'original_name':'created_at',
                         'dtype': 'timestamp',
                         'target_name': 'epic_created_at',
                         'cast_type': 'hard'},

                      {  'original_name':'updated_at',
                         'dtype': 'timestamp',
                         'target_name': 'epic_updated_at',
                         'cast_type': 'soft'}
                  ]
%}


WITH source AS (

	SELECT *
	FROM raw.gitlab_dotcom.epics

), renamed AS (

    SELECT

      LENGTH(title)                                   as epic_title_length,
      LENGTH(description)                             as epic_description_length,
      TO_TIMESTAMP(cast(_updated_at as int))          as epics_last_updated,
      {{cast_data_types(data_maps)}}

    FROM source


)

SELECT *
FROM renamed