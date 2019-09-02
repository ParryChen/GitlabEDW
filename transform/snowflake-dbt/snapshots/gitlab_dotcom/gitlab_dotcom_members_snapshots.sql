{% snapshot gitlab_dotcom_members_snapshots %}

    {{
        config(
          target_database='{{ env_var("SNOWFLAKE_LOAD_DATABASE") }}',
          target_schema='snapshots',
          unique_key='member_id',
          strategy='timestamp',
          updated_at='invite_created_at',
        )
    }}
    
    SELECT * 
    FROM {{ ref('gitlab_dotcom_members') }}
    
{% endsnapshot %}
