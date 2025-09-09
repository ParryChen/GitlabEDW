{{ config(
    materialized="table",
    tags=["mnpi_exception"]
) }}

{{ simple_cte([
    ('dim_contact_email','dim_contact_email'),
    ('bdg_contact_email_crm_account','bdg_contact_email_crm_account'),
    ('sfdc_account_source','sfdc_account_source'),
    ('sfdc_contact_source','sfdc_contact_source'),
    ('dim_billing_account','dim_billing_account')
]) }},

-- Base contact email data
base_contacts AS (
  SELECT
    dim_contact_email_id,
    email,
    domain_name,
    job_title,
    first_name,
    last_name,
    full_name,
    created_date,
    street,
    city,
    state,
    country,
    postal_code,
    account_name,
    phone,
    is_opted_out,
    is_sfdc_opted_out,
    is_marketo_opted_out,
    is_gainsight_opted_out,
    is_rally_opted_out,
    is_gldc_opted_in,
    source_system_array
  FROM dim_contact_email
  WHERE is_in_sfdc = TRUE
),

-- Get CRM account relationships via bridge table
contact_crm_accounts AS (
  SELECT DISTINCT
    bdg.email,
    bdg.dim_crm_account_id,
    bdg.sfdc_record_id,
    sfdc_account_source.is_jihu_account
  FROM bdg_contact_email_crm_account AS bdg
  LEFT JOIN sfdc_account_source
    ON bdg.dim_crm_account_id = sfdc_account_source.account_id
  WHERE bdg.dim_crm_account_id IS NOT NULL
),

-- Enhanced SFDC contact data
sfdc_contact_enhanced AS (
  SELECT
    contact_email  AS email,
    contact_id,
    account_id     AS dim_crm_account_id,
    contact_role,
    inactive_contact,
    account_type,

    -- Contact fields mapped to GS Contact 1 equivalent
    contact_email  AS email_gc,
    CASE
      WHEN account_id IS NOT NULL THEN contact_id
    END            AS contact_sfdc_id_gc,
    is_cdb_paid_tier,
    is_group_namespace_owner,
    is_group_maintainer_of_saas_paid_tier,

    -- Account relationship
    account_id     AS account_sfdc_id_gc,

    -- Status field
    contact_status AS contact_status_gc

  FROM sfdc_contact_source
  WHERE is_deleted = FALSE
    AND contact_email IS NOT NULL
),

-- Get billing account details for SOLDTO_GC logic
billing_accounts AS (
  SELECT
    dim_crm_account_id,
    sold_to_country,
    -- SOLDTO_GC logic: TRUE if sold_to_country is not NULL
    COALESCE (sold_to_country IS NOT NULL, FALSE) AS soldto_gc
  FROM dim_billing_account
  WHERE sold_to_country IS NOT NULL
),

-- Join everything together
enhanced_contacts AS (
  SELECT
    -- Base contact information
    base_contacts.*,

    -- CRM Account relationship
    contact_crm_accounts.dim_crm_account_id,
    contact_crm_accounts.sfdc_record_id,
    contact_crm_accounts.is_jihu_account,

    -- SFDC Contact enhanced fields (GS Contact 1 replacements)
    sfdc_enhanced.email_gc,
    sfdc_enhanced.contact_sfdc_id_gc,
    sfdc_enhanced.account_sfdc_id_gc,
    sfdc_enhanced.contact_role,
    sfdc_enhanced.contact_status_gc,
    sfdc_enhanced.is_cdb_paid_tier,
    sfdc_enhanced.is_group_namespace_owner,
    sfdc_enhanced.is_group_maintainer_of_saas_paid_tier,
    sfdc_enhanced.account_type,


    -- Billing account fields (SOLDTO_GC replacement)
    billing_accounts.sold_to_country,
    billing_accounts.soldto_gc,

    -- Inactive logic 
    NOT COALESCE (sfdc_enhanced.inactive_contact = FALSE
    AND contact_crm_accounts.dim_crm_account_id IS NOT NULL, FALSE) AS inactive_gc

  FROM base_contacts
  LEFT JOIN contact_crm_accounts
    ON base_contacts.email = contact_crm_accounts.email
  LEFT JOIN sfdc_contact_enhanced AS sfdc_enhanced
    ON base_contacts.email = sfdc_enhanced.email
  LEFT JOIN billing_accounts
    ON contact_crm_accounts.dim_crm_account_id = billing_accounts.dim_crm_account_id
),

-- Final model with all transformations
final AS (
  SELECT
    -- Primary identifiers
    dim_contact_email_id,
    email,
    dim_crm_account_id,
    sfdc_record_id,

    -- Core contact information  
    domain_name,
    first_name,
    last_name,
    full_name,
    job_title,

    -- Geographical details
    street,
    city,
    state,
    country,
    postal_code,

    -- Contact details
    phone,
    account_name,

    -- Opt-out preferences
    is_opted_out,
    is_sfdc_opted_out,
    is_marketo_opted_out,
    is_gainsight_opted_out,
    is_rally_opted_out,
    is_gldc_opted_in,

    -- GS Contact 1 replacement fields
    email_gc,
    contact_sfdc_id_gc,
    account_sfdc_id_gc,
    contact_status_gc,
    contact_role,
    CASE
      WHEN is_cdb_paid_tier = TRUE AND is_group_maintainer_of_saas_paid_tier = TRUE
        THEN 'SAAS_MAINTAINER_GC'
      WHEN LOWER(contact_role) IN ('accounting', 'economic buyer', 'procurement')
        THEN 'PROCUREMENT_GC'
      WHEN LOWER(contact_role) IN ('champion/influencer', 'development lead', 'project manager')
        THEN 'MANAGER_GC'
      WHEN LOWER(contact_role) IN ('security lead', 'technical')
        THEN 'SECURITY_GC'
      WHEN LOWER(contact_role) IN ('decision maker', 'economic buyer', 'evaluator', 'executive sponsor')
        THEN 'EXECUTIVE_SPONSOR_GC'
      WHEN LOWER(contact_role) = 'executive sponsor' AND is_jihu_account = FALSE
        THEN 'CHAMPION_GC'
      WHEN (is_cdb_paid_tier = TRUE AND (is_group_maintainer_of_saas_paid_tier = TRUE OR account_type = 'Customer'))
        THEN 'SAAS OWNERS'
      ELSE contact_role
    END                                 AS persona_mapping,
    COALESCE (account_type IN ('Customer', 'Prospect', 'Former Customer')
    AND inactive_gc = FALSE
    AND contact_sfdc_id_gc IS NOT NULL
    AND email IS NOT NULL
    AND account_sfdc_id_gc IS NOT NULL
    AND is_jihu_account = FALSE, FALSE) AS cs_source_filter,
    inactive_gc,
    soldto_gc,
    sold_to_country

  FROM enhanced_contacts
)

SELECT * FROM final
