{%set data_maps = [
                      {  'original_name': 'id',
                         'dtype': 'integer',
                         'target_name': 'approver_group_id',
                         'cast_type': 'hard'},

                      {  'original_name':'target_type',
                         'dtype': 'text',
                         'target_name': 'target_type',
                         'cast_type': 'hard'},

                      {  'original_name': 'group_id',
                         'dtype': 'integer',
                         'target_name': 'group_id',
                         'cast_type': 'hard'},

                      {   'original_name': 'created_at',
                          'dtype': 'timestamp',
                          'target_name': 'approver_group_created_at',
                          'cast_type': 'hard'},

                      {   'original_name': 'updated_at',
                          'dtype': 'timestamp',
                          'target_name': 'approver_group_created_at',
                          'cast_type': 'hard'}
                  ]
%}

WITH source AS (

	SELECT *
	FROM raw.gitlab_dotcom.approver_groups
	WHERE id != 'id'

), renamed AS (

    SELECT

      {{cast_data_types(data_maps)}}

    FROM source

)

SELECT *
FROM renamed