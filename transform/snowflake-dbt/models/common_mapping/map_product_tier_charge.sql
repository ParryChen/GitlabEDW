{{ simple_cte([
    ('zuora_product_rate_plan_charge_source','zuora_product_rate_plan_charge_source'),
    ('zuora_product_rate_plan_source','zuora_product_rate_plan_source'),
    ('zuora_product_source', 'zuora_product_source')
]) }}

, final AS (

    SELECT
      CASE
        WHEN
          zuora_product_rate_plan_charge_source.charge_tier = 'Not Applicable'
            THEN 'Not Applicable' 
        WHEN zuora_product_rate_plan_charge_source.charge_deployment_type = 'Dedicated' -- This allows us to differentiate between GitLab.com and Dedicated delivery type for Ultimate tier
            THEN CONCAT(zuora_product_rate_plan_charge_source.charge_deployment_type, ' - ', zuora_product_rate_plan_charge_source.charge_tier) 
        WHEN LOWER(zuora_product_rate_plan_charge_source.product_rate_plan_charge_name) LIKE 'basic%'
            THEN 'Basic'
        WHEN LOWER(zuora_product_rate_plan_charge_source.product_rate_plan_charge_name) LIKE 'plus%'
            THEN 'Plus'
        WHEN LOWER(zuora_product_rate_plan_charge_source.product_rate_plan_charge_name) LIKE 'standard%'
            THEN 'Standard'
        WHEN LOWER(zuora_product_rate_plan_charge_source.product_rate_plan_charge_name) LIKE 'gold%'
            THEN 'SaaS - Gold'
        WHEN LOWER(zuora_product_rate_plan_charge_source.product_rate_plan_charge_name) LIKE 'silver%'
            THEN 'SaaS - Silver'
        WHEN LOWER(zuora_product_rate_plan_charge_source.product_rate_plan_charge_name) LIKE 'gitlab enterprise edition%'
            THEN 'Self-Managed - Starter'
        ELSE CONCAT(zuora_product_rate_plan_charge_source.charge_delivery_type, ' - ', zuora_product_rate_plan_charge_source.charge_tier)
      END                                                           AS product_tier_historical,
      zuora_product_rate_plan_charge_source.product_rate_plan_charge_id,
      zuora_product_rate_plan_source.product_rate_plan_id,
      zuora_product_rate_plan_charge_source.product_rate_plan_charge_name,
      zuora_product_rate_plan_charge_source.product_rate_plan_charge_description,
      zuora_product_rate_plan_source.product_rate_plan_name,
      zuora_product_rate_plan_source.product_rate_plan_category,
      zuora_product_rate_plan_charge_source.is_seat,
      CASE
        WHEN charge_tier = 'Ultimate'
          THEN 3
        WHEN charge_tier = 'Premium'
          THEN 2
        WHEN charge_tier IN ('Bronze', 'Starter')
          THEN 1
        ELSE 0
      END                                                           AS product_ranking,
      zuora_product_rate_plan_charge_source.charge_tier,
      zuora_product_rate_plan_charge_source.charge_delivery_type,
      zuora_product_rate_plan_charge_source.charge_deployment_type,
      zuora_product_source.category AS product_category,
      zuora_product_rate_plan_source.effective_start_date::DATE,
      zuora_product_rate_plan_source.effective_end_date::DATE
    FROM zuora_product_rate_plan_charge_source 
    INNER JOIN zuora_product_rate_plan_source 
      ON zuora_product_rate_plan_charge_source.product_rate_plan_id = zuora_product_rate_plan_source.product_rate_plan_id
    INNER JOIN zuora_product_source 
      ON zuora_product_rate_plan_source.product_id = zuora_product_source.product_id

)

SELECT *
FROM final
