{{ config(
    tags=["mnpi_exception"]
) }}

WITH zuora_product AS (

    SELECT *
    FROM {{ ref('zuora_product_source') }}

), zuora_product_rate_plan AS (

    SELECT *
    FROM {{ ref('zuora_product_rate_plan_source') }}

), zuora_product_rate_plan_charge AS (

    SELECT *
    FROM {{ ref('zuora_product_rate_plan_charge_source') }}

), sfdc_zuora_product AS (

    SELECT *
    FROM {{ ref('sfdc_zqu_zproduct_source') }}

), sfdc_zuora_product_rate_plan AS (

    SELECT *
    FROM {{ ref('sfdc_zqu_product_rate_plan_source') }}

), zuora_product_rate_plan_charge_tier AS (

    SELECT *
    FROM {{ ref('zuora_product_rate_plan_charge_tier_source') }}

), common_product_tier AS (

    SELECT *
    FROM {{ ref('prep_product_tier') }}

), common_product_tier_mapping AS (

    SELECT *
    FROM {{ ref('map_product_tier') }}

), joined AS (

    SELECT
      -- ids
      zuora_product_rate_plan_charge.product_rate_plan_charge_id                        AS dim_product_detail_id,
      zuora_product.product_id                                                          AS product_id,
      common_product_tier.dim_product_tier_id                                           AS dim_product_tier_id,
      zuora_product_rate_plan.product_rate_plan_id                                      AS product_rate_plan_id,
      zuora_product_rate_plan_charge.product_rate_plan_charge_id                        AS product_rate_plan_charge_id,

      -- fields
      zuora_product_rate_plan.product_rate_plan_name                                    AS product_rate_plan_name,
      zuora_product_rate_plan_charge.product_rate_plan_charge_name                      AS product_rate_plan_charge_name,
      zuora_product.product_name                                                        AS product_name,
      zuora_product.sku                                                                 AS product_sku,
      common_product_tier.product_tier_historical                                       AS product_tier_historical,
      common_product_tier.product_tier_historical_short                                 AS product_tier_historical_short,
      common_product_tier.product_tier_name                                             AS product_tier_name,
      common_product_tier.product_tier_name_short                                       AS product_tier_name_short,
      common_product_tier_mapping.product_delivery_type                                 AS product_delivery_type,
      common_product_tier_mapping.product_deployment_type                               AS product_deployment_type,
      common_product_tier_mapping.product_category                                      AS product_category,
      sfdc_zuora_product_rate_plan.product_category                                     AS product_rate_plan_category,
      CASE
        WHEN LOWER(zuora_product_rate_plan.product_rate_plan_name) LIKE '%support%'
          THEN 'Support Only'
        ELSE 'Full Service'
      END                                                                               AS service_type,
      LOWER(zuora_product_rate_plan.product_rate_plan_name) LIKE '%reporter access%'    AS is_reporter_license,
      zuora_product.effective_start_date                                                AS effective_start_date,
      zuora_product.effective_end_date                                                  AS effective_end_date,
      common_product_tier_mapping.product_ranking                                       AS product_ranking,
      CASE
        WHEN LOWER(zuora_product_rate_plan.product_rate_plan_name) LIKE ANY ('%oss%', '%edu%')
          THEN TRUE
        ELSE FALSE
      END                                                                               AS is_oss_or_edu_rate_plan,
      CASE
        WHEN common_product_tier.product_tier_name = 'Storage' 
            OR product_rate_plan_charge_name LIKE 'Dedicated - Administration%' 
            OR product_rate_plan_charge_name LIKE 'Dedicated - Storage%'
        THEN FALSE
        ELSE TRUE
      END                                                                               AS is_licensed_user,
      CASE
        WHEN common_product_tier.product_tier_name = 'Storage' 
            OR zuora_product_rate_plan.product_rate_plan_name LIKE '%EDU%'
            OR product_rate_plan_charge_name LIKE 'Dedicated - Administration%' 
            OR product_rate_plan_charge_name LIKE 'Dedicated - Storage%'
        THEN FALSE
        ELSE TRUE
      END                                                                               AS is_arpu,
      MIN(zuora_product_rate_plan_charge_tier.price)                                    AS billing_list_price
    FROM zuora_product
    INNER JOIN sfdc_zuora_product 
      ON sfdc_zuora_product.zqu_sku = zuora_product.sku
    LEFT JOIN sfdc_zuora_product_rate_plan 
      ON sfdc_zuora_product.zqu_zproduct_id = sfdc_zuora_product_rate_plan.zqu_zproduct_id 
    INNER JOIN zuora_product_rate_plan
      ON zuora_product.product_id = zuora_product_rate_plan.product_id
      AND zuora_product_rate_plan.product_rate_plan_id = sfdc_zuora_product_rate_plan.zqu_zuora_id
    INNER JOIN zuora_product_rate_plan_charge
      ON zuora_product_rate_plan.product_rate_plan_id = zuora_product_rate_plan_charge.product_rate_plan_id
    INNER JOIN zuora_product_rate_plan_charge_tier
      ON zuora_product_rate_plan_charge.product_rate_plan_charge_id = zuora_product_rate_plan_charge_tier.product_rate_plan_charge_id
    LEFT JOIN common_product_tier_mapping
      ON zuora_product_rate_plan_charge.product_rate_plan_id = common_product_tier_mapping.product_rate_plan_id
    LEFT JOIN common_product_tier
      ON common_product_tier_mapping.product_tier_historical = common_product_tier.product_tier_historical
    WHERE zuora_product.is_deleted = FALSE
      AND zuora_product_rate_plan_charge_tier.currency = 'USD'
      AND zuora_product_rate_plan_charge_tier.active = TRUE
    {{ dbt_utils.group_by(n=22) }}
    ORDER BY 1, 3

), final AS (--add annualized billing list price
            -- and add product detail related custom sql from tableau

    SELECT
      joined.*,
      CASE
        WHEN LOWER(product_rate_plan_name)          LIKE '%month%'
          OR LOWER(product_rate_plan_charge_name)   LIKE '%month%'
          OR LOWER(product_name)                    LIKE '%month%'
          THEN (billing_list_price*12)
        WHEN LOWER(product_rate_plan_name)          LIKE '%2 year%'
          OR LOWER(product_rate_plan_charge_name)   LIKE '%2 year%'
          OR LOWER(product_name)                    LIKE '%2 year%'
          THEN (billing_list_price/2)
        WHEN LOWER(product_rate_plan_name)          LIKE '%3 year%'
          OR LOWER(product_rate_plan_charge_name)   LIKE '%3 year%'
          OR LOWER(product_name)                    LIKE '%3 year%'
          THEN (billing_list_price/3)
        WHEN LOWER(product_rate_plan_name)          LIKE '%4 year%'
          OR LOWER(product_rate_plan_charge_name)   LIKE '%4 year%'
          OR LOWER(product_name)                    LIKE '%4 year%'
          THEN (billing_list_price/4)
        WHEN LOWER(product_rate_plan_name)          LIKE '%5 year%'
          OR LOWER(product_rate_plan_charge_name)   LIKE '%5 year%'
          OR LOWER(product_name)                    LIKE '%5 year%'
          THEN (billing_list_price/5)
        ELSE billing_list_price
      END                                                                               AS annual_billing_list_price,
      CASE
        WHEN product_category                       LIKE '%Self%' 
          OR product_details                        LIKE '%Self%' 
          OR product_category                       LIKE '%Starter%'
          OR product_details                        LIKE '%Starter%' 
          THEN 'Self-Managed'
        WHEN product_category                       LIKE '%SaaS%' 
          OR product_details                        LIKE '%SaaS%' 
          OR product_category                       LIKE '%Bronze%'
          OR product_details                        LIKE '%Bronze%' 
          OR product_category                       LIKE '%Silver%' 
          OR product_details                        LIKE '%Silver%'
          OR product_category                       LIKE '%Gold%' 
          OR product_details                        LIKE '%Gold%' 
          THEN 'SaaS'
        WHEN product_details                        NOT LIKE '%SaaS%'
          AND (product_details                      LIKE '%Premium%' 
          OR product_details                        LIKE '%Ultimate%') 
          THEN 'Self-Managed'
        WHEN product_category                       LIKE '%Storage%' 
          OR product_details                        LIKE '%Storage%' 
          THEN 'Storage'
        ELSE 'Other'
      END                                                                                AS delivery, -- needs new name
      CASE 
        WHEN lower(product_category)                LIKE '%dedicated%' 
          AND lower(product_details)                NOT LIKE '%engineer%' 
          THEN 'Dedicated'
        WHEN lower(product_category)                LIKE '%ultimate%' 
          THEN 'Ultimate'
        WHEN lower(product_category)                LIKE '%premium%' 
          THEN 'Premium'
        WHEN lower(product_category)                LIKE ANY ('%code suggestions%', '%duo pro%', '%duo%') 
          THEN 'Code Suggestions'
        WHEN lower(product_category)                LIKE ANY ('%plan sku%', '%atlassian%', '%agile%') 
          THEN 'Plan'
      END                                                                                AS product_category_adj,
      CASE 
        WHEN PRODUCT_CATEGORY                       LIKE 'Self-Managed%' 
          THEN 'Self-Managed' 
        WHEN PRODUCT_CATEGORY                       LIKE 'SaaS%' 
          THEN 'SaaS'
        WHEN PRODUCT_CATEGORY                       LIKE 'Git%Storage%' 
          THEN 'SaaS'
        WHEN PRODUCT_CATEGORY                       LIKE 'Starter%' 
          THEN 'Self-Managed'
        ELSE 'SaaS' 
      END                                                                                AS product_delivery_type2, --needs a new name
      CASE 
        WHEN PRODUCT_CATEGORY                       LIKE '%Ultimate%' 
          THEN 'Ultimate' 
        WHEN PRODUCT_CATEGORY                       LIKE '%Premium%' 
          THEN 'Premium'
        WHEN PRODUCT_CATEGORY                       LIKE '%Bronze%' 
          OR PRODUCT_CATEGORY                       LIKE '%Starter%' 
          THEN 'Bronze/Starter'
        WHEN product_details                        ILIKE '%duo%' 
          THEN 'Duo'
        WHEN product_details                        ILIKE '%code suggestions%' 
          THEN 'Duo'
        WHEN product_details                        ILIKE '%enterprise agile planning%' 
          THEN 'Enterprise Agile Planning'
        WHEN product_details                        ILIKE '%12x5%' 
          THEN '12x5'
        WHEN product_details                        ILIKE '%24x7%' 
          THEN '24x7'
        ELSE 'Others' 
      END                                                                                AS product_name2, -- needs a new name
      CASE 
        WHEN PRODUCT_CATEGORY                       LIKE '%Ultimate%' 
          THEN 'Ultimate' 
        WHEN PRODUCT_CATEGORY                       LIKE '%Premium%' 
          THEN 'Premium'
        WHEN PRODUCT_CATEGORY                       LIKE '%Bronze%' 
          OR PRODUCT_CATEGORY                       LIKE '%Starter%' 
          THEN 'Bronze/Starter'
        ELSE 'Others' 
      END                                                                                AS product_name3, -- needs a new name
      CASE 
        WHEN product_name                           NOT IN ('Ultimate', 'Premium', 'Bronze/Starter') 
          THEN 'All Others' 
        ELSE product_name 
      END                                                                                AS product_name4, -- needs a new name
      CASE 
        WHEN lower(opportunity_name)                LIKE '%dedicated%' 
          THEN 'Dedicated'
        WHEN lower(opportunity_name)                LIKE '%ultimate%' 
          THEN'Ultimate'
        WHEN lower(opportunity_name)                LIKE '%premium%' 
          THEN 'Premium'
        WHEN lower(opportunity_name)                LIKE ANY ('%code suggestions%', '%duo pro%', '%duo%') 
          THEN 'Code Suggestions'
        WHEN lower(opportunity_name)                LIKE ANY ('%plan sku%', '%atlassian%', '%agile%') 
          THEN 'Plan'
      END                                                                                AS product_oppname_calc,
      CASE                                                                                                                                                                                                                                                                                                                                                                                                
        WHEN product_tier_name                      LIKE '%Ultimate%' 
          THEN 3                                                                                                                                                                                                                                                                                                                                                                                                
        WHEN product_tier_name                      IN ('SaaS - Silver' , 'Self-Managed - Premium', 'SaaS - Premium')                                                                                                                                                                                                                                                                                                                                                                                                
          THEN 2                                                                                                                                                                                                                                                                                                                                                                                                
        WHEN product_tier_name                      IN ('SaaS - Bronze', 'Self-Managed - Starter')                                                                                                                                                                                                                                                                                                                                                                                                
          THEN 1                                                                                                                                                                                                                                                                                                                                                                                                
        ELSE 0                                                                                                                                                                                                                                                                                                                                                                                                
      END                                                                                AS product_ranking2, -- needs a new name
      CASE
        WHEN product_category                       LIKE '%Premium%' 
          OR product_details                        LIKE '%Premium%' 
          THEN 'Premium'
        WHEN product_category                       LIKE '%Ultimate%' 
          OR product_details                        LIKE '%Ultimate%' 
          THEN 'Ultimate'
        WHEN product_category                       LIKE '%Bronze%' 
          OR product_details                        LIKE '%Bronze%' 
          THEN 'Bronze'
        WHEN product_category                       LIKE '%Starter%' 
          OR product_details                        LIKE '%Starter%' 
          THEN 'Starter'
        WHEN product_category                       LIKE '%Storage%' 
          OR product_details                        LIKE '%Storage%' 
          THEN 'Storage'
        WHEN product_category                       LIKE '%Silver%' 
          OR product_details                        LIKE '%Silver%' 
          THEN 'Silver'
        WHEN product_category                       LIKE '%Gold%' 
          OR product_details                        LIKE '%Gold%' 
          THEN 'Gold'
        WHEN product_category                       LIKE 'CI%' 
          OR product_details                        LIKE 'CI%' 
          THEN 'CI'
        WHEN product_category                       LIKE '%omput%' 
          OR product_details                        LIKE '%omput%' 
          THEN 'CI'
        WHEN product_category                       LIKE '%Duo%' 
          OR product_details                        LIKE '%Duo%' 
          THEN 'Duo Pro'
        WHEN product_category                       LIKE '%uggestion%' 
          OR product_details                        LIKE '%uggestion%' 
          THEN 'Duo Pro'
        WHEN product_category                       LIKE '%Agile%' 
          OR product_details                        LIKE '%Agile%' 
          THEN 'Enterprise Agile Planning'
        ELSE product_category
      END                                                                               AS product_tier,
    FROM joined

)

{{ dbt_audit(
    cte_ref="final",
    created_by="@ischweickartDD",
    updated_by="@snalamaru",
    created_date="2020-12-16",
    updated_date="2024-06-03"
) }}
