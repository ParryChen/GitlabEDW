with source as (

    SELECT * 
    FROM {{ source('zendesk_stitch', 'users') }}

    
),

renamed as (
    
    SELECT
        
        --ids
        id                                                                                  AS user_id,
        
        -- removed external_id,
        organization_id,
        
        --fields
        name,
        email,
        restricted_agent,
        role,
        suspended,
        
        --dates
        created_at,
        last_login_at,
        updated_at,
        convert_timezone('America/Los_Angeles',convert_timezone('UTC',current_timestamp())) AS _last_dbt_run

    FROM source

)

SELECT * 
FROM renamed
