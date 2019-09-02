{% snapshot customers_db_orders_snapshots %}

    {{
        config(
          target_database='RAW',
          target_schema='snapshots',
          unique_key='order_id',
          strategy='timestamp',
          updated_at='order_updated_at',
        )
    }}
    
    SELECT * 
    FROM {{ ref('customers_db_orders') }}

{% endsnapshot %}
