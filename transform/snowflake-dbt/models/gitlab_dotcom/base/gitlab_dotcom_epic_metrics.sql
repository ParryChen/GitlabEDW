{%set data_maps = [
                      {  'original_name': 'epic_id',
                         'dtype': 'integer',
                         'target_name': 'epic_id',
                         'cast_type': 'hard'},

                      {  'original_name':'created_at',
                         'dtype': 'timestamp',
                         'target_name': 'epic_metrics_created_at',
                         'cast_type': 'hard'},

                      {  'original_name': 'updated_at',
                         'dtype': 'timestamp',
                         'target_name': 'epic_metrics_updated_at',
                         'cast_type': 'hard'}
                  ]
%}


WITH source AS (

	SELECT *
	FROM raw.gitlab_dotcom.epic_metrics

), renamed AS (

    SELECT
      to_timestamp(cast(_updated_at as int))      as epic_metrics_last_updated_at,
      {{cast_data_types(data_maps)}}


    FROM source


)

SELECT *
FROM renamed