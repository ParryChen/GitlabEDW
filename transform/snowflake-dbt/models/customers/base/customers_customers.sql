{#
-- Schema.rb:  https://gitlab.com/gitlab-org/customers-gitlab-com/blob/master/db/schema.rb
#}

WITH source AS (

    SELECT * FROM {{ var("database") }}.tap_postgres.customers_db_customers
),

renamed AS (
  SELECT DISTINCT
    id AS customer_id,
    --first_name,
    --last_name,
    created_at AS customer_created_at,
    updated_at AS customer_updated_at,
    --email,
    --encrypted_password,
    --reset_password_token,
    --reset_password_sent_at,
    --remember_created_at,
    sign_in_count,
    current_sign_in_at,
    last_sign_in_at,
    --current_sign_in_ip,
    --last_sign_in_ip,
    --provider,
    --uid,
    zuora_account_id,
    --country,
    --state,
    --city,
    --zip_code,
    --vat_code,
    --company,
    salesforce_account_id,
    billable,
    DENSE_RANK() OVER (
      PARTITION BY customer_id
      ORDER BY customer_updated_at DESC
    ) AS row_number
    --access_token,
    --confirmation_token,
    --confirmed_at,
    --confirmation_sent_at,
    --unconfirmed_email,
    --address_1,
    --address_2
 FROM source
)

SELECT *
FROM renamed
WHERE row_number = 1
