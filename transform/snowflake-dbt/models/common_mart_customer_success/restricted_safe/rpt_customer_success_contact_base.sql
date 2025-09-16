{{ config(
    materialized="table",
    tags=["mnpi_exception"]
) }}

{{ simple_cte([
    ('dim_contact_email','dim_contact_email'),
    ('bdg_contact_email_crm_account','bdg_contact_email_crm_account'),
    ('sfdc_account_source','sfdc_account_source'),
    ('sfdc_contact_source','sfdc_contact_source'),
    ('dim_billing_account','dim_billing_account'),
    ('company','company')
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
    sfdc_account_source.is_jihu_account,
    sfdc_account_source.account_id_18,
    account_id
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
    account_demographics_geo,
    usergem_no_longer_at_company,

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
    contact_status AS contact_status_gc,
    gitlab_com_last_login_date

  FROM sfdc_contact_source
  WHERE is_deleted = FALSE
    AND contact_email IS NOT NULL
),

-- Get billing account details for SOLDTO_GC logic
billing_accounts AS (
  SELECT
    dim_crm_account_id,
    sold_to_country,
    sold_to_work_email,
    company.of_git_lab_admins_gc    AS gitlab_admins_count,
    company.restricted_account_2_gc AS restricted_account
  FROM dim_billing_account
  LEFT JOIN company
    ON dim_billing_account.sfdc_account_id = company.sfdc_account_id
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
    contact_crm_accounts.account_id_18,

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
    sfdc_enhanced.usergem_no_longer_at_company,
    sfdc_enhanced.account_demographics_geo,
    sfdc_enhanced.gitlab_com_last_login_date,


    -- Billing account fields (SOLDTO_GC replacement)
    billing_accounts.sold_to_country,
    billing_accounts.sold_to_work_email,
    billing_accounts.gitlab_admins_count,
    billing_accounts.restricted_account,

    -- Inactive logic 
    NOT COALESCE(
      sfdc_enhanced.inactive_contact = FALSE
      AND contact_crm_accounts.dim_crm_account_id IS NOT NULL, FALSE
    ) AS inactive_gc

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
    gitlab_com_last_login_date,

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
    -- GS Contact Personas
    COALESCE(is_jihu_account = FALSE AND LOWER(contact_role) LIKE '%gitlab admin%', FALSE)                                       AS is_gitlab_admin,

    COALESCE(sold_to_work_email IS NOT NULL AND gitlab_admins_count = 0, FALSE)                                                  AS is_no_admin_sold,

    COALESCE(is_cdb_paid_tier = TRUE AND is_group_maintainer_of_saas_paid_tier = TRUE, FALSE)                                    AS is_saas_maintainer,

    COALESCE(LOWER(contact_role) LIKE ANY ('%accounting%', '%economic buyer%', '%procurement%'), FALSE)                          AS is_procurement,

    COALESCE(LOWER(contact_role) LIKE ANY ('%champion/influencer%', '%development lead%', '%project manager%'), FALSE)           AS is_manager,

    COALESCE(LOWER(contact_role) = 'executive sponsor' AND is_jihu_account = FALSE, FALSE)                                       AS is_champion,

    COALESCE(LOWER(contact_role) LIKE ANY ('%security lead%', '%technical%'), FALSE)                                             AS is_security,

    COALESCE(LOWER(contact_role) LIKE ANY ('%decision maker%', '%economic buyer%', '%evaluator%', '%executive sponsor%'), FALSE) AS is_executive_sponsor,

    COALESCE(LOWER(contact_role) LIKE ANY ('%business user%', '%development lead technical%'), FALSE)                            AS is_engineer,

    COALESCE(is_cdb_paid_tier = TRUE AND (is_group_maintainer_of_saas_paid_tier = TRUE OR account_type = 'Customer'), FALSE)     AS is_saas_owners,
    /*
    CASE
      WHEN is_jihu_account = FALSE AND LOWER(contact_role) LIKE '%gitlab admin%'
        THEN 'GITLAB_ADMIN_GC'
      WHEN sold_to_work_email IS NOT NULL AND gitlab_admins_count=0
        THEN 'NO_ADMIN_SOLD '
      WHEN is_cdb_paid_tier = TRUE AND is_group_maintainer_of_saas_paid_tier = TRUE
        THEN 'SAAS_MAINTAINER_GC'
      WHEN LOWER(contact_role) LIKE ANY ('%accounting%', '%economic buyer%', '%procurement%')
        THEN 'PROCUREMENT_GC'
      WHEN LOWER(contact_role) LIKE ANY ('%champion/influencer%', '%development lead%', '%project manager%')
        THEN 'MANAGER_GC'
      WHEN LOWER(contact_role) = 'executive sponsor' AND is_jihu_account = FALSE
        THEN 'CHAMPION_GC'
      WHEN LOWER(contact_role) LIKE ANY ('%security lead%','%technical%')
        THEN 'SECURITY_GC'
      WHEN LOWER(contact_role) LIKE ANY ('%decision maker%','%economic buyer%','%evaluator%','%executive sponsor%')
        THEN 'EXECUTIVE_SPONSOR_GC'
      WHEN LOWER(contact_role) LIKE ANY ('%business user%','%development lead technical%')
        THEN 'ENGINEER_GC'
      WHEN (is_cdb_paid_tier = TRUE AND (is_group_maintainer_of_saas_paid_tier = TRUE OR account_type = 'Customer'))
        THEN 'SAAS OWNERS'
      ELSE contact_role
    END                                 AS persona_mapping, */
    COALESCE(
      account_type IN ('Customer', 'Prospect', 'Former Customer')
      AND dim_crm_account_id IS NOT NULL
      AND inactive_gc = FALSE
      AND contact_sfdc_id_gc IS NOT NULL
      AND account_id_18 IS NOT NULL
      AND email IS NOT NULL
      AND restricted_account != 'Restricted Party'
      AND account_sfdc_id_gc IS NOT NULL
      AND account_demographics_geo != 'JIHU'
      AND (usergem_no_longer_at_company = FALSE OR usergem_no_longer_at_company IS NOT NULL), FALSE
    )                                                                                                                            AS cs_source_filter,
    inactive_gc,
    -- SOLDTO_GC 
    COALESCE(
      sold_to_work_email IS NOT NULL
      AND
      is_jihu_account = FALSE, FALSE
    )                                                                                                                            AS soldto_gc

  FROM enhanced_contacts
)

SELECT * FROM final
