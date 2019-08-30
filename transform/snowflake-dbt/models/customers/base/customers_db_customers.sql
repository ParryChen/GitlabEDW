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
    confirmation_sent_at
 FROM source
 WHERE rank_in_key = 1
)

SELECT *
FROM renamed
