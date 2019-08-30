{{ config({
    "schema": "staging"
    })
}}

WITH source AS (

	SELECT
    *,
		ROW_NUMBER() OVER (PARTITION BY id ORDER BY UPDATED_AT DESC) AS rank_in_key
  FROM {{ source('customers', 'customers_db_customers') }}

), renamed AS (

  SELECT DISTINCT
    id::INTEGER                      AS customer_id,
    created_at::TIMESTAMP            AS customer_created_at,
    updated_at::TIMESTAMP            AS customer_updated_at,
    -- sign_in_count,
    current_sign_in_at::TIMESTAMP,
    last_sign_in_at::TIMESTAMP,
    --current_sign_in_ip,
    --last_sign_in_ip,
    provider::VARCHAR                AS customer_provider,
    uid::VARCHAR                     AS customer_uid,
    zuora_account_id::VARCHAR,
    country::VARCHAR,
    state::VARCHAR,
    city::VARCHAR,
    company::VARCHAR,
    salesforce_account_id::VARCHAR  AS sfdc_account_id,
    billable::BOOLEAN,
    access_token::VARCHAR,
    confirmation_token::VARCHAR,
    confirmed_at::TIMESTAMP,
    confirmation_sent_at::TIMESTAMP
 FROM source
 WHERE rank_in_key = 1
)

SELECT *
FROM renamed
