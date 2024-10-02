{{ config(
    snowflake_warehouse="lab_transforming_xs"
) }}

WITH source as (

	SELECT *
  	  FROM {{ source('greenhouse', 'events') }}

), renamed as (

	SELECT

            --key
            id::NUMBER      AS greenhouse_event_id,

            --info
            name::varchar   AS greenhouse_event_name

	FROM source

)

SELECT *
FROM renamed
