{%set data_maps = [
                      {  'original_name': 'id',
                         'dtype': 'integer',
                         'target_name': 'issue_metrics_id',
                         'cast_type': 'hard'},

                      {  'original_name':'issue_id',
                         'dtype': 'integer',
                         'target_name': 'issue_id',
                         'cast_type': 'hard'},

                      {  'original_name': 'first_mentioned_in_commit_at',
                         'dtype': 'timestamp',
                         'target_name': 'first_mentioned_in_commit_at',
                         'cast_type': 'soft'},

                      {   'original_name': 'first_associated_with_milestone_at',
                          'dtype': 'timestamp',
                          'target_name': 'first_associated_with_milestone_at',
                          'cast_type': 'hard'},

                      {   'original_name': 'first_added_to_board_at',
                          'dtype': 'timestamp',
                          'target_name': 'first_added_to_board_at',
                          'cast_type': 'hard'}

                      {   'original_name': 'created_at',
                          'dtype': 'timestamp',
                          'target_name': 'issue_created_at',
                          'cast_type': 'hard'},

                      {   'original_name': 'updated_at',
                          'dtype': 'timestamp',
                          'target_name': 'issue_metrics_updated_at',
                          'cast_type': 'hard'}
                  ]
%}

WITH source AS (

	SELECT *
	FROM raw.gitlab_dotcom.issue_metrics
	WHERE id != 'id'

), renamed AS (

    SELECT

      {{cast_data_types(data_maps)}}


    FROM source


)

SELECT *
FROM renamed