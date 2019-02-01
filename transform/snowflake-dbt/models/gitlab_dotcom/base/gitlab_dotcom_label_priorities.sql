{%set data_maps = [
                      {  'original_name': 'id',
                         'dtype': 'integer',
                         'target_name': 'label_priority_id',
                         'cast_type': 'hard'},

                      {  'original_name':'project_id',
                         'dtype': 'integer',
                         'target_name': 'project_id',
                         'cast_type': 'hard'},

                      {  'original_name': 'label_id',
                         'dtype': 'integer',
                         'target_name': 'label_id',
                         'cast_type': 'hard'},

                      {  'original_name': 'priority',
                         'dtype': 'integer',
                         'target_name': 'priority',
                         'cast_type': 'hard'},

                      {   'original_name': 'created_at',
                          'dtype': 'timestamp',
                          'target_name': 'label_priority_created_at',
                          'cast_type': 'hard'},

                      {   'original_name': 'updated_at',
                          'dtype': 'timestamp',
                          'target_name': 'label_priority_created_at',
                          'cast_type': 'hard'}
                  ]
%}


WITH source AS (

	SELECT *
	FROM raw.gitlab_dotcom.label_priorities
	WHERE id != 'id'

), renamed AS (

    SELECT

      {{cast_data_types(data_maps)}}

    FROM source


)

SELECT *
FROM renamed