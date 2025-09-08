WITH source AS (
  SELECT *
  FROM GONG.GONG_DATA_CLOUD.crm_deals
),

renamed AS (
  SELECT
    crm_deal_id::STRING                 AS crm_deal_id,
    workspace_id::STRING                AS workspace_id,
    deal_id::STRING                     AS deal_id,
    crm_system::STRING                  AS crm_system,
    name::STRING                        AS deal_name,
    stage::STRING                       AS stage,
    amount::NUMBER                      AS amount,
    currency::STRING                    AS currency,
    probability::NUMBER                 AS probability,
    expected_close_date::DATE           AS expected_close_date,
    actual_close_date::DATE             AS actual_close_date,
    is_won::BOOLEAN                     AS is_won,
    is_closed::BOOLEAN                  AS is_closed,
    owner_user_id::STRING               AS owner_user_id,
    account_id::STRING                  AS account_id,
    lead_source::STRING                 AS lead_source,
    deal_type::STRING                   AS deal_type,
    next_step::STRING                   AS next_step,
    created_date::TIMESTAMP             AS created_at,
    updated_date::TIMESTAMP             AS updated_at,
    sync_status::STRING                 AS sync_status,
    last_sync_date::TIMESTAMP           AS last_sync_at,
    custom_fields::VARIANT              AS custom_fields,
    _fivetran_deleted::BOOLEAN          AS _fivetran_deleted,
    _fivetran_synced::TIMESTAMP         AS _fivetran_synced
  FROM source
)

SELECT * FROM renamed