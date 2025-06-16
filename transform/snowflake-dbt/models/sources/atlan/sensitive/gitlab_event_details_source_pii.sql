WITH source AS (

    SELECT *
    FROM {{ source('atlan', 'gitlab_event_details') }}

), renamed AS (

    SELECT
      usage_timestamp::TIMESTAMP    AS usage_timestamp,
      enrichment_event::VARCHAR        AS enrichment_event,
      link::VARCHAR          AS link,
      account_name::VARCHAR                AS account_name,
      email::VARCHAR        AS email,
      username::VARCHAR          AS username,
      role::VARCHAR                AS role,
      event_count::INT             AS event_count
      
    FROM source

)

SELECT *
FROM renamed