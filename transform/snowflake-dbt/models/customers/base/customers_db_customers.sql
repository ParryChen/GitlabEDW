{{ config({
    "schema": "staging"
    })
}}

WITH renamed AS (
  SELECT DISTINCT
    id                                   AS customer_id,
    created_at                           AS customer_created_at,
    updated_at                           AS customer_updated_at,
    -- sign_in_count,
    current_sign_in_at,
    last_sign_in_at,
    current_sign_in_ip,
    last_sign_in_ip,
    provider                             AS customer_provider,
    uid                                  AS customer_uid,
    zuora_account_id,
    country,
    state,
    city,
    company,
    salesforce_account_id                AS sfdc_account_id,
    billable,
    access_token,
    confirmation_token,
    confirmed_at,
    confirmation_sent_at,
    DENSE_RANK() OVER (
      PARTITION BY customer_id
      ORDER BY customer_updated_at DESC) AS row_number
 FROM {{ source('customers', 'customers_db_customers') }}
)

SELECT *
FROM renamed
WHERE row_number = 1
