{{
  config(
    materialized = 'incremental',
    unique_key = 'dim_crm_account_id',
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
    ('opportunities', 'prep_crm_opportunity_live')
]) }},

prep_crm_account_daily_snapshot AS (

  SELECT 
    accounts.*
  FROM accounts 
  LEFT JOIN opportunities
    ON accounts.dim_crm_account_id = opportunities.dim_crm_account_id -- join still TBD as fanning might happen here
  WHERE accounts.snapshot_date = '2024-02-01' -- this is the date used to evaluate whether an account was a base account in that year
  OR (
    accounts.snapshot_date = '2025-01-31' 
    AND opportunities.sales_qualified_source = 'Web Direct' -- sales qualified source appears on the opportunity object
    AND accounts.crm_account_created_date between '2024-05-01' and '2025-01-31'
    )

),

-- ** OR statement above ^ If we need to go back and retroactively attribute Web Direct created accounts 
  -- as Base Prospects for FY25 that got created throughout the year,
  -- we can use a second snapshot that we filter to Web Direct, 
  -- and add the accounts into the list of possible base prospects of accounts created in FY25 that were Web Direct generated

deduplicated_accounts AS (
  -- For this deduplication step we are only concerned with having 1 row per dim_crm_account_id
  -- not necessarily in any particular order so we use ANY_VALUE rather than a window function

  SELECT 
    dim_crm_account_id,
    ANY_VALUE(crm_account_created_date)               AS crm_account_created_date,
    ANY_VALUE(parent_crm_account_max_family_employee) AS parent_crm_account_max_family_employee,
    ANY_VALUE(crm_account_type)                       AS crm_account_type,
    ANY_VALUE(pubsec_type)                            AS pubsec_type,
    ANY_VALUE(parent_crm_account_geo)                 AS parent_crm_account_geo,
    ANY_VALUE(parent_crm_account_upa_country_name)    AS parent_crm_account_upa_country_name,
    ANY_VALUE(parent_crm_account_industry)            AS parent_crm_account_industry,
    ANY_VALUE(parent_crm_account_region)              AS parent_crm_account_region,
    ANY_VALUE(it_spend)                               AS it_spend,
    ANY_VALUE(parent_crm_account_lam_dev_count)       AS parent_crm_account_lam_dev_count
  FROM prep_crm_account_daily_snapshot
  GROUP BY dim_crm_account_id

),

segmenting_accounts AS (

  -- This section runs only on the first run
  SELECT 
    dim_crm_account_id,
    CASE
      -- Don't consider accounts created in FY25
      WHEN crm_account_created_date = '2024-02-01' 
        THEN 'Not Base Prospect - account new in FY25'

      -- First check: Less than 250 employees
      WHEN parent_crm_account_max_family_employee < 250 
          THEN 'Not Base Prospect - <250 Employees'
      
      -- Check for exclusions - customer status
      WHEN crm_account_type = 'Customer' 
          THEN 'Not Base Prospect - Existing Customer'
      
      -- Check for exclusions - public sector
      WHEN pubsec_type IS NOT NULL 
          THEN 'Not Base Prospect - PubSec'
      
      -- Check for regional exclusions
      WHEN parent_crm_account_geo = 'APJ' 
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
      
      -- Catch all, to be determined what we call this
      ELSE 'Excluded' 
      END AS base_prospect_type_fy25
  FROM deduplicated_accounts

),

final AS (

  SELECT
    dim_crm_account_id,
    IFF(base_prospect_type_fy25 = 'BASE', TRUE, FALSE) AS is_base_prospect_account_fy25 -- Boolean flag used downstream
  FROM segmenting_accounts

)
SELECT *
FROM final

{% endif %}
