{%set data_maps = [
                      {  'original_name': 'id',
                         'dtype': 'integer',
                         'target_name': 'label_id',
                         'cast_type': 'hard'},

                      {  'original_name':'color',
                         'dtype': 'text',
                         'target_name': 'color',
                         'cast_type': 'hard'},

                      {  'original_name':'template',
                         'dtype': 'text',
                         'target_name': 'template',
                         'cast_type': 'hard'},

                      {  'original_name': 'project_id',
                         'dtype': 'integer',
                         'target_name': 'project_id',
                         'cast_type': 'hard'},

                      {  'original_name': 'group_id',
                         'dtype': 'integer',
                         'target_name': 'group_id',
                         'cast_type': 'hard'},

                      {   'original_name': 'created_at',
                          'dtype': 'timestamp',
                          'target_name': 'label_created_at',
                          'cast_type': 'hard'},

                      {   'original_name': 'updated_at',
                          'dtype': 'timestamp',
                          'target_name': 'label_updated_at',
                          'cast_type': 'hard'}
                  ]
%}


WITH source AS (

	SELECT *
	FROM raw.gitlab_dotcom.labels

), renamed AS (

    SELECT

      TO_TIMESTAMP(CAST(_updated_at as integer))          as labels_last_updated_at
      {{cast_data_types(data_maps)}}

    FROM source


)

SELECT *
FROM renamed