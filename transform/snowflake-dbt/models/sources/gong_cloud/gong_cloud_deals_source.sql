WITH source AS (
  SELECT *
  FROM GONG.GONG_DATA_CLOUD.deals
),

renamed AS (
  SELECT
    deal_id::STRING                     AS deal_id,
    workspace_id::STRING                AS workspace_id,
    account_id::STRING                  AS account_id,
    name::STRING                        AS deal_name,
    stage::STRING                       AS stage,
    amount::NUMBER                      AS amount,
    currency::STRING                    AS currency,
    probability::NUMBER                 AS probability,
    expected_close_date::DATE           AS expected_close_date,
    actual_close_date::DATE             AS actual_close_date,
    owner_user_id::STRING               AS owner_user_id,
    created_date::TIMESTAMP             AS created_at,
    updated_date::TIMESTAMP             AS updated_at,
    last_activity_date::TIMESTAMP       AS last_activity_at,
    deal_type::STRING                   AS deal_type,
    lead_source::STRING                 AS lead_source,
    next_step::STRING                   AS next_step,
    custom_fields::VARIANT              AS custom_fields,
    crm_deal_id::STRING                 AS crm_deal_id,
    crm_system::STRING                  AS crm_system,
    is_won::BOOLEAN                     AS is_won,
    is_closed::BOOLEAN                  AS is_closed,
    _fivetran_deleted::BOOLEAN          AS _fivetran_deleted,
    _fivetran_synced::TIMESTAMP         AS _fivetran_synced
  FROM source
)

SELECT * FROM renamed