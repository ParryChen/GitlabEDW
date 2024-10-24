WITH source AS (

    SELECT *
    FROM {{ source('customers', 'customers_db_license_seat_links') }}

), renamed AS (

    SELECT
      zuora_subscription_id::VARCHAR     AS zuora_subscription_id,
      zuora_subscription_name::VARCHAR   AS zuora_subscription_name,
      hostname::VARCHAR                  AS hostname,
      instance_identifier::VARCHAR       AS uuid,
      order_id::NUMBER                   AS order_id,
      report_timestamp::TIMESTAMP        AS report_timestamp,
      report_timestamp::DATE             AS report_date,
      license_starts_on::DATE            AS license_starts_on,
      created_at::TIMESTAMP              AS created_at,
      updated_at::TIMESTAMP              AS updated_at,
      active_user_count::NUMBER          AS active_user_count,
      license_user_count::NUMBER         AS license_user_count,
      max_historical_user_count::NUMBER  AS max_historical_user_count,
      add_on_metrics::VARIANT            AS add_on_metrics_user_count
    FROM source
    LEFT JOIN LATERAL FLATTEN(INPUT => PARSE_JSON(add_on_metrics_user_count), OUTER => TRUE)
    QUALIFY ROW_NUMBER() OVER (PARTITION BY zuora_subscription_id, hostname, uuid, report_date ORDER BY updated_at DESC) = 1

),

flattened AS (

  SELECT
    renamed.zuora_subscription_id,
    renamed.hostname,
    renamed.uuid,
    renamed.report_date,
    TRIM(unnest.value['add_on_type'], '"') AS add_on_type,
    unnest.value['assigned_seats'] AS assigned_seats,
    unnest.value['purchased_seats'] AS purchased_seats
  FROM renamed
  LEFT JOIN LATERAL FLATTEN(INPUT => PARSE_JSON(add_on_metrics_user_count), OUTER => TRUE) AS unnest

)

SELECT 
  renamed.*,
  IFF(flattened.add_on_type = 'code_suggestions', 'duo_pro', flattened.add_on_type) AS add_on_type,
  flattened.assigned_seats,
  flattened.purchased_seats
FROM renamed
LEFT JOIN flattened 
  ON renamed.zuora_subscription_id = flattened.zuora_subscription_id
  AND renamed.hostname = flattened.hostname
  AND renamed.uuid = flattened.uuid
  AND renamed.report_date = flattened.report_date
