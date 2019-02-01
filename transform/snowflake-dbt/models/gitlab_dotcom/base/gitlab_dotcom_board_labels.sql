{%set data_maps = [
                      {  'original_name': 'id',
                         'dtype': 'integer',
                         'target_name': 'board_label_relation_id',
                         'cast_type': 'hard'},

                      {  'original_name':'board_id',
                         'dtype': 'text',
                         'target_name': 'board_id',
                         'cast_type': 'hard'},

                      {  'original_name': 'label_id',
                         'dtype': 'integer',
                         'target_name': 'label_id',
                         'cast_type': 'hard'}
                  ]
%}

WITH source AS (

	SELECT *
	FROM raw.gitlab_dotcom.board_labels
	WHERE id != 'id'

), renamed AS (

    SELECT

      {{cast_data_types(data_maps)}}

    FROM source

)

SELECT *
FROM renamed