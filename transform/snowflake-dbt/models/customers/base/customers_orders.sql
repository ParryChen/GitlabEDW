{#
-- Schema.rb:  https://gitlab.com/gitlab-org/customers-gitlab-com/blob/master/db/schema.rb
#}


WITH source as (

    SELECT * FROM {{ var("database") }}.tap_postgres.customers_db_orders
),

renamed AS (
  SELECT DISTINCT
    id AS order_id,
    customer_id,
    product_rate_plan_id,
    subscription_id,
    subscription_name,
    start_date AS order_start_date,
    end_date AS order_end_date,
    quantity AS order_quantity,
    created_at AS order_created_at,
    updated_at AS order_updated_at
    --gl_namespace_id,
    --gl_namespace_name,
    --amendment_type,
    --trial,
    --last_extra_ci_minutes_sync_at,
 FROM source
)

SELECT *
FROM renamed
