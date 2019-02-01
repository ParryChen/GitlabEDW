{%set data_maps = [
                      {  'original_name': 'id',
                         'dtype': 'integer',
                         'target_name': 'board_id',
                         'cast_type': 'hard'},

                      {  'original_name':'project_id',
                         'dtype': 'text',
                         'target_name': 'project_id',
                         'cast_type': 'hard'},

                      {  'original_name': 'created_at',
                         'dtype': 'timestamp',
                         'target_name': 'board_created_at',
                         'cast_type': 'hard'},

                      {  'original_name': 'updated_at',
                         'dtype': 'timestamp',
                         'target_name': 'board_updated_at',
                         'cast_type': 'hard'},

                      {  'original_name': 'milestone_id',
                         'dtype': 'integer',
                         'target_name': 'milestone_id',
                         'cast_type': 'hard'},

                      {  'original_name': 'group_id',
                         'dtype': 'integer',
                         'target_name': 'group_id',
                         'cast_type': 'hard'},

                      {  'original_name': 'weight',
                         'dtype': 'integer',
                         'target_name': 'weight',
                         'cast_type': 'hard'}

                  ]
%}


WITH source AS (

	SELECT *
	FROM raw.gitlab_dotcom.boards
	WHERE id != 'id'

), renamed AS (

    SELECT

      {{cast_data_types(data_maps)}}

    FROM source

)

SELECT *
FROM renamed