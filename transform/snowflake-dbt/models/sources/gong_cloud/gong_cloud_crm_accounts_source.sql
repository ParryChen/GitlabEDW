WITH source AS (
  SELECT *
  FROM GONG.GONG_DATA_CLOUD.crm_accounts
),

renamed AS (
  SELECT
    crm_account_id::STRING              AS crm_account_id,
    workspace_id::STRING                AS workspace_id,
    account_id::STRING                  AS account_id,
    crm_system::STRING                  AS crm_system,
    name::STRING                        AS account_name,
    type::STRING                        AS account_type,
    industry::STRING                    AS industry,
    annual_revenue::NUMBER              AS annual_revenue,
    employee_count::NUMBER              AS employee_count,
    website::STRING                     AS website,
    phone::STRING                       AS phone,
    billing_address::VARIANT            AS billing_address,
    shipping_address::VARIANT           AS shipping_address,
    owner_user_id::STRING               AS owner_user_id,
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