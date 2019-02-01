{%set data_maps = [
                      {  'original_name': 'id',
                         'dtype': 'integer',
                         'target_name': 'label_link_id',
                         'cast_type': 'hard'},

                      {  'original_name':'label_id',
                         'dtype': 'integer',
                         'target_name': 'label_id',
                         'cast_type': 'hard'},

                      {  'original_name': 'target_id',
                         'dtype': 'integer',
                         'target_name': 'target_id',
                         'cast_type': 'hard'},

                      {  'original_name': 'target_type',
                         'dtype': 'text',
                         'target_name': 'target_type',
                         'cast_type': 'hard'},

                      {   'original_name': 'created_at',
                          'dtype': 'timestamp',
                          'target_name': 'label_link_created_at',
                          'cast_type': 'hard'},

                      {   'original_name': 'updated_at',
                          'dtype': 'timestamp',
                          'target_name': 'label_link_created_at',
                          'cast_type': 'hard'}
                  ]
%}

WITH source AS (

	SELECT *
	FROM raw.gitlab_dotcom.label_links
	WHERE id != 'id'

), renamed AS (

    SELECT

      {{cast_data_types(data_maps)}}

    FROM source


)

SELECT *
FROM renamed