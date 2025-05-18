{{
  config(
    materialized = 'incremental',
    unique_key = 'surrogate_key',
    on_schema_change = 'sync_all_columns'
  )
}}

{% if is_incremental() %}

  -- This section runs on subsequent runs, but returns no rows
  -- effectively making this a static table after the first run
  -- evenutually we can consider converting this into a seed once 
  -- stakeholders are satisfied with the way base accounts are classified
  SELECT *
  FROM {{this}}  
  WHERE 1 = 0  -- This ensures no rows are returned

{% else %}

{{ simple_cte([
    ('accounts', 'prep_crm_account_daily_snapshot'),
    ('opportunities', 'prep_crm_opportunity_live'),
    ('users','prep_crm_user')
]) }},

source AS (

  SELECT 
    -- IDs
    accounts.dim_crm_account_id,
    opportunities.dim_crm_opportunity_id,

    -- Account fields used in segmentation of Base accounts
    accounts.crm_account_created_date,
    accounts.crm_account_type,
    accounts.parent_crm_account_max_family_employee,
    accounts.pubsec_type,
    accounts.parent_crm_account_geo,
    accounts.parent_crm_account_region,
    accounts.parent_crm_account_upa_country_name,
    accounts.parent_crm_account_industry,
    accounts.it_spend,
    accounts.parent_crm_account_lam_dev_count,

    -- User Fields
    users.user_role_name                 AS opportunity_owner_role,
    users.crm_user_region                AS report_region

  FROM accounts   
  LEFT JOIN opportunities
    ON accounts.dim_crm_account_id = opportunities.dim_crm_account_id 
  LEFT JOIN users
    ON opportunities.dim_crm_user_id = users.dim_crm_user_id
  WHERE accounts.snapshot_date = '2024-02-01' -- this is the date used to evaluate whether an account was a base account in that year
  OR (
    -- The purpose of this section is to also include Web Direct accounts created within the specified timeframe
    -- the business wants to include WD-created accounts that were created during Fiscal Quarters 2-4, but not ones created in Q1.
    accounts.snapshot_date = '2025-01-31' 
    AND opportunities.sales_qualified_source = 'Web Direct' 
    AND accounts.crm_account_created_date between '2024-05-01' and '2025-01-31'
    )

),

-- Create a unique business key for each row
-- This will handle both cases:
-- 1. When opportunity_id exists, use it
-- 2. When opportunity_id is null, use account_id
with_business_key AS (
  SELECT 
    *,
    CASE 
      WHEN dim_crm_opportunity_id IS NOT NULL THEN 'opp_' || dim_crm_opportunity_id
      ELSE 'acc_' || dim_crm_account_id
    END AS business_key
  FROM source
),

deduplicated AS (

  -- expected output is 1 row for all account_ids that have a non-null opportunity_id
  -- as well as 1 row for account_ids that have null opportunity_id
  -- this allows downstream joining on the opportunity_id while we retain visibility of all the accounts
  SELECT 
      -- IDs
      business_key,
      dim_crm_account_id,
      dim_crm_opportunity_id,
      
      
      -- Account fields used in segmentation of Base accounts
      crm_account_created_date,
      crm_account_type,
      parent_crm_account_max_family_employee,
      pubsec_type,
      parent_crm_account_geo,
      parent_crm_account_region,
      parent_crm_account_upa_country_name,
      parent_crm_account_industry,
      it_spend,
      parent_crm_account_lam_dev_count,
      
      -- User Fields
      opportunity_owner_role,
      report_region
  FROM with_business_key
  QUALIFY ROW_NUMBER() OVER (
      PARTITION BY business_key
      ORDER BY crm_account_created_date
  ) = 1

),

segmentation AS (

  -- This section runs only on the first run
  SELECT 
    business_key, -- for troubleshooting
    dim_crm_account_id,
    dim_crm_opportunity_id,
    opportunity_owner_role,
    report_region,
    parent_crm_account_max_family_employee,
    it_spend,
    CASE
      WHEN crm_account_created_date = '2024-02-01' -- Don't consider accounts created on day 1 of FY25
        THEN 'Not Base Prospect - account new in FY25'
      WHEN parent_crm_account_max_family_employee < 250 -- Less than 250 employees
          THEN 'Not Base Prospect - <250 Employees'
      WHEN crm_account_type = 'Customer' -- Check for exclusions - customer status
          THEN 'Not Base Prospect - Existing Customer'
      WHEN pubsec_type IS NOT NULL -- Check for exclusions - public sector
          THEN 'Not Base Prospect - PubSec'
      
      WHEN parent_crm_account_geo = 'APJ' -- Check for regional exclusions
          THEN 'Not Base Prospect - APJ'
      WHEN parent_crm_account_upa_country_name IN ('RUS', 'EGC', 'META', 'LATAM') 
          THEN 'Not Base Prospect - Excluded Region'
      WHEN parent_crm_account_upa_country_name IN ('Israel', 'Italy', 'Spain', 'Portugal') 
          THEN 'Not Base Prospect - ITIB/IL'
      WHEN parent_crm_account_geo = 'AMER' 
        AND parent_crm_account_industry = 'Finance' 
          THEN 'Not Base Prospect - AMER FinServ'
      WHEN parent_crm_account_region = 'TELCO' 
          THEN 'Not Base Prospect - TELCO'
      
      -- Check for target industry 
      WHEN parent_crm_account_industry NOT IN (
        'Aerospace & Defense', 'Automotive', 'Banking', 'Business Services', 'Education',
        'Finance', 'Government', 'Hospitality', 'Insurance', 'Internet Software & Services',
        'Machinery', 'Manufacturing', 'Media', 'Other', 'Retail',
        'Technology', 'Telecommunications', 'Transportation') 
          THEN 'Not Base Prospect - Non-Target Industry'
      
      -- For larger companies (4000+ employees) with IT spend < $250,000
      WHEN parent_crm_account_max_family_employee > 4000 
        AND (it_spend <= 250000 OR it_spend IS NULL)
        THEN 'BASE - LARGE'
      
      -- For mid-sized companies (250-3999 employees)
      WHEN parent_crm_account_max_family_employee BETWEEN 250 AND 4000 
        AND (parent_crm_account_lam_dev_count IS NULL OR parent_crm_account_lam_dev_count < 80)
          THEN 'BASE - MID-MARKET'
      WHEN parent_crm_account_max_family_employee BETWEEN 250 AND 4000 
        AND parent_crm_account_lam_dev_count >= 80
          THEN 'Not Base Prospect - High LAM Dev Count'
      
      ELSE 'Excluded' 
      END AS base_prospect_type_fy25
  FROM deduplicated

),

final AS (

  SELECT
    {{ dbt_utils.generate_surrogate_key(['business_key']) }}              AS surrogate_key,
    business_key, -- for troubleshooting
    dim_crm_account_id,
    dim_crm_opportunity_id,
    opportunity_owner_role,
    report_region,
    parent_crm_account_max_family_employee,
    it_spend,
    IFF(base_prospect_type_fy25 IN ('BASE - MID-MARKET', 'BASE - LARGE'), 
      TRUE, 
      FALSE)                                                              AS is_base_prospect_account_fy25, -- Boolean flag used downstream
    IFF(base_prospect_type_fy25 IN ('BASE - MID-MARKET', 'BASE - LARGE'),
      'BASE',
      report_region)                                                      AS calculated_base_prospect_region_fy25
  FROM segmentation

)
SELECT *
FROM final

{% endif %}
