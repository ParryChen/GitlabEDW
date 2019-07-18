{{ config({
    "schema": "analytics",
    "post-hook": "grant select on {{this}} to role reporter"
    })
}}

WITH source as (

	SELECT * FROM raw.greenhouse.interviewers

), renamed as (

	SELECT distinct "user" as interviewer_name
	FROM source

)

SELECT *
FROM renamed
