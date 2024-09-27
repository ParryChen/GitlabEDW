{% snapshot sfdc_bizible_person_snapshots %}

    {{
        config(
          unique_key='id',
          strategy='timestamp',
          updated_at='systemmodstamp',
        )
    }}
    
    SELECT * 
    FROM {{ source('salesforce', 'bizible_person') }}
    
{% endsnapshot %}
