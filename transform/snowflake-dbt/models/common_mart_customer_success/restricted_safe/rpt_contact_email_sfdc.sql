{{ config(
    materialized="table",
    tags=["mnpi_exception"]
) }}

{{ simple_cte([
    ('dim_contact_email','dim_contact_email'),
    ('bdg_contact_email_crm_account','bdg_contact_email_crm_account'),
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
    -- System flags
    is_in_marketo,
    is_in_iterable,
    is_in_sfdc,
    is_in_commonroom,
    is_in_gitlabdotcom,
    is_in_zuora,
    is_in_customerdot,
    is_in_zendesk,
    is_in_qualtrics,
    is_in_gainsight,
    is_in_levelup,
    is_in_rally,
    is_in_mailgun,
    source_system_array
  FROM dim_contact_email
  WHERE is_in_sfdc = TRUE
),

-- Get CRM account relationships via bridge table
contact_crm_accounts AS (
  SELECT DISTINCT
    bdg.email,
    bdg.dim_crm_account_id,
    bdg.sfdc_record_id
  FROM bdg_contact_email_crm_account AS bdg
  WHERE bdg.dim_crm_account_id IS NOT NULL
),

-- Enhanced SFDC contact data
sfdc_contact_enhanced AS (
  SELECT
    contact_email AS email,
    contact_id,
    account_id AS dim_crm_account_id,
    contact_role,
    
    -- Contact fields mapped to GS Contact 1 equivalent
    contact_email AS email_gc,
    CASE 
      WHEN account_id IS NOT NULL THEN contact_id 
      ELSE NULL 
    END AS contact_sfdc_id_gc,
    
    -- Account relationship
    account_id AS account_sfdc_id_gc,
    
    -- Status field
    contact_status AS contact_status_gc,
    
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
    CASE 
      WHEN sold_to_country IS NOT NULL THEN TRUE 
      ELSE FALSE 
    END AS soldto_gc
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
    
    -- SFDC Contact enhanced fields (GS Contact 1 replacements)
    sfdc_enhanced.email_gc,
    sfdc_enhanced.contact_sfdc_id_gc,
    sfdc_enhanced.account_sfdc_id_gc,
    sfdc_enhanced.contact_role,
    
    -- Billing account fields (SOLDTO_GC replacement)
    billing_accounts.sold_to_country,
    billing_accounts.soldto_gc,
    
    -- Derived fields for compatibility with GS Contact 1 object
    CASE 
      WHEN base_contacts.email IS NOT NULL 
        AND contact_crm_accounts.dim_crm_account_id IS NOT NULL 
      THEN TRUE 
      ELSE FALSE 
    END AS active_gc,
    
    CASE
      WHEN sfdc_enhanced.contact_sfdc_id_gc IS NOT NULL THEN 'Contact'
      WHEN contact_crm_accounts.sfdc_record_id IS NOT NULL THEN 'Lead' 
      ELSE NULL
    END AS contact_status_gc,
    
    -- Inactive logic (opposite of active)
    CASE 
      WHEN base_contacts.email IS NOT NULL 
        AND contact_crm_accounts.dim_crm_account_id IS NOT NULL 
      THEN FALSE 
      ELSE TRUE 
    END AS inactive_gc
    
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
    street AS street,
    city AS city,
    state AS state,
    country AS country,
    postal_code AS postal_code,
    
    -- Contact details
    phone AS phone,
    account_name,
    
    -- Opt-out preferences
    is_opted_out,
    is_sfdc_opted_out,
    is_marketo_opted_out,
    is_gainsight_opted_out,
    is_rally_opted_out,
    is_gldc_opted_in,
    
    -- System presence flags
    is_in_marketo,
    is_in_iterable, 
    is_in_sfdc,
    is_in_commonroom,
    is_in_gitlabdotcom,
    is_in_zuora,
    is_in_customerdot,
    is_in_zendesk,
    is_in_qualtrics,
    is_in_gainsight,
    is_in_levelup,
    is_in_rally,
    is_in_mailgun,
    source_system_array,
    
    -- GS Contact 1 replacement fields
    email_gc,
    contact_sfdc_id_gc,
    account_sfdc_id_gc,
    contact_status_gc,
    contact_role,
    active_gc,
    inactive_gc,
    soldto_gc,
    sold_to_country,
    
  FROM enhanced_contacts
)

SELECT * FROM final