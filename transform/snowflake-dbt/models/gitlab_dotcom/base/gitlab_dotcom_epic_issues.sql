{%set data_maps = [
                      {  'original_name': 'id',
                         'dtype': 'integer',
                         'target_name': 'epic_issues_relation_id',
                         'cast_type': 'hard'},

                      {  'original_name':'epic_id',
                         'dtype': 'integer',
                         'target_name': 'epic_id',
                         'cast_type': 'hard'},

                      {  'original_name': 'issue_id',
                         'dtype': 'integer',
                         'target_name': 'issue_id',
                         'cast_type': 'hard'},

                      {  'original_name': 'relative_position',
                         'dtype': 'integer',
                         'target_name': 'epic_issue_relative_position',
                         'cast_type': 'hard'}
                  ]
%}

WITH source AS (

	SELECT *
	FROM raw.gitlab_dotcom.epic_issues
	WHERE id != 'id'

), renamed AS (

    SELECT

      {{cast_data_types(data_maps)}}

    FROM source


)

SELECT *
FROM renamed