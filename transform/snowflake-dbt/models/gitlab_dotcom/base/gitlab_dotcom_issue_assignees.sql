{%set data_maps = [
                      {  'original_name': 'user_id',
                         'dtype': 'integer',
                         'target_name': 'user_id',
                         'cast_type': 'hard'},

                      {  'original_name':'issue_id',
                         'dtype': 'integer',
                         'target_name': 'issue_id',
                         'cast_type': 'hard'}
                  ]
%}


WITH source AS (

	SELECT *
	FROM raw.gitlab_dotcom.issue_assignees
	WHERE id != 'id'
), renamed AS (

    SELECT

      {{cast_data_types(data_maps)}}

    FROM source


)

SELECT *
FROM renamed