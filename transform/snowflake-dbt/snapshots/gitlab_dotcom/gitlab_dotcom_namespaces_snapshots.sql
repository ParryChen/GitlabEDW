{% snapshot gitlab_dotcom_namespaces_snapshots %}

    {{
        config(
          target_database='RAW',
          target_schema='snapshots',
          unique_key='namespace_id',
          strategy='timestamp',
          updated_at='namespace_updated_at',
        )
    }}
    
    WITH source as (

    	SELECT 
        *, 
        ROW_NUMBER() OVER (PARTITION BY id ORDER BY UPDATED_AT DESC) AS namespaces_rank_in_key
      
      FROM {{ source('gitlab_dotcom', 'namespaces') }}

    )
    
    SELECT *
    FROM source
    WHERE namespaces_rank_in_key = 1 }}
    
{% endsnapshot %}
