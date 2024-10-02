{{ config(
    snowflake_warehouse="lab_transforming_xs"
) }}

WITH source as (

	SELECT *
  	  FROM {{ source('greenhouse', 'user_actions') }}

), renamed as (

	SELECT

                --keys
                id::NUMBER          AS user_action_id,
                job_id::NUMBER      AS job_id,
                user_id::NUMBER     AS user_id,

                --info
                type::varchar       AS user_action_type


	FROM source

)

SELECT *
FROM renamed
