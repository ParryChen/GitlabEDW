{% snapshot customers_db_customers_snapshots %}

    {{
        config(
          target_database='RAW',
          target_schema='snapshots',
          unique_key='customer_id',
          strategy='timestamp',
          updated_at='customer_updated_at',
        )
    }}
    
    SELECT * 
    FROM {{ ref('customers_db_customers') }}
    
{% endsnapshot %}
