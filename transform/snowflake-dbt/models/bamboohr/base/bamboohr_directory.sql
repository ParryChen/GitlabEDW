{{ config({ "schema": "sensitive" }) }}

WITH source AS (

			SELECT *
	    FROM {{ source('bamboohr', 'directory') }}
	    ORDER BY uploaded_at DESC
	    LIMIT 1

), intermediate as (

      SELECT d.value as data_by_row
      FROM source,
      LATERAL FLATTEN(INPUT => parse_json(jsontext), outer => true) d

), renamed AS (

    SELECT
        d.value:id::bigint as employee_id,
				d.value:displayName::varchar as full_name,
        d.value:jobTitle::varchar as job_title
    FROM source

)

SELECT *
FROM renamed
