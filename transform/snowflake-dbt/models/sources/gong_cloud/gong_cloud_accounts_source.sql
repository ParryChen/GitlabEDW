WITH source AS (
  SELECT *
  FROM GONG.GONG_DATA_CLOUD.accounts
),

renamed AS (
  SELECT
    account_id::STRING                  AS account_id,
    workspace_id::STRING                AS workspace_id,
    name::STRING                        AS account_name,
    domain::STRING                      AS domain,
    industry::STRING                    AS industry,
    company_size::STRING                AS company_size,
    annual_revenue::NUMBER              AS annual_revenue,
    website::STRING                     AS website,
    phone::STRING                       AS phone,
    address::VARIANT                    AS address,
    owner_user_id::STRING               AS owner_user_id,
    created_date::TIMESTAMP             AS created_at,
    updated_date::TIMESTAMP             AS updated_at,
    custom_fields::VARIANT              AS custom_fields,
    crm_account_id::STRING              AS crm_account_id,
    crm_system::STRING                  AS crm_system,
    is_active::BOOLEAN                  AS is_active,
    _fivetran_deleted::BOOLEAN          AS _fivetran_deleted,
    _fivetran_synced::TIMESTAMP         AS _fivetran_synced
  FROM source
)

SELECT * FROM renamed