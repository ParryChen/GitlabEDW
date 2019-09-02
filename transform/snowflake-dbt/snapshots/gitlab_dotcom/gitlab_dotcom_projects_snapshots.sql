{% snapshot gitlab_dotcom_projects_snapshots %}

    {{
        config(
          target_database='RAW',
          target_schema='snapshots',
          unique_key='project_id',
          strategy='timestamp',
          updated_at='project_updated_at',
        )
    }}
    
    SELECT * 
    FROM {{ ref('gitlab_dotcom_projects') }}
    
{% endsnapshot %}
