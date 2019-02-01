{%set data_maps = [
                      {  'original_name': 'id',
                         'dtype': 'integer',
                         'target_name': 'approval_id',
                         'cast_type': 'hard'},

                      {  'original_name':'merge_request_id',
                         'dtype': 'integer',
                         'target_name':
                         'merge_request_id',
                         'cast_type': 'hard'},

                      {  'original_name': 'user_id',
                         'dtype': 'integer',
                         'target_name': 'user_id',
                         'cast_type': 'hard'},

                      {   'original_name': 'created_at',
                          'dtype': 'timestamp',
                          'target_name': 'approval_created_at',
                          'cast_type': 'hard'},

                      {   'original_name': 'updated_at',
                          'dtype': 'timestamp',
                          'target_name': 'updated_at_created_at',
                          'cast_type': 'hard'}
                  ]
%}

WITH source AS (

	SELECT *
	FROM raw.gitlab_dotcom.approvals
	WHERE NOT id ilike 'id'

), renamed AS (

    SELECT

      {{cast_data_types(data_maps)}}

    FROM source

)

SELECT *
FROM renamed
