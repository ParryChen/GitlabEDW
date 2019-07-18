{{ config({
    "schema": "analytics",
    "post-hook": "grant select on {{this}} to role reporter"
    })
}}

WITH source AS (

	SELECT *
	FROM {{ source('sheetload', 'historical_counts_maintainers_engineers') }}

), renamed AS (


	SELECT  date_week::date AS date_week,
			domain,
            maintainers::number,
            engineers::number

	FROM source

)

SELECT *
FROM renamed
