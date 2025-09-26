{{ simple_cte([
    ('zuora_product_rate_plan_charge_source','zuora_product_rate_plan_charge_source'),
    ('zuora_product_rate_plan_source','zuora_product_rate_plan_source'),
    ('zuora_product_source', 'zuora_product_source'),
    ('product_charge_overwrite', 'product_charge_overwrite')
]) }}

, final AS (

    SELECT
      zuora_product_rate_plan_charge_source.product_rate_plan_charge_id,
      zuora_product_rate_plan_charge_source.product_rate_plan_id,
      zuora_product_rate_plan_charge_source.product_rate_plan_charge_name,
      COALESCE(product_charge_overwrite.product_tier_historical,
      CASE
        WHEN
          zuora_product_rate_plan_charge_source.charge_tier = 'Not Applicable'
            THEN 'Not Applicable' 
        WHEN zuora_product_rate_plan_charge_source.charge_deployment_type = 'Dedicated' -- This allows us to differentiate between GitLab.com and Dedicated delivery type for Ultimate tier
            THEN CONCAT(zuora_product_rate_plan_charge_source.charge_deployment_type, ' - ', zuora_product_rate_plan_charge_source.charge_tier) 
        ELSE CONCAT(zuora_product_rate_plan_charge_source.charge_delivery_type, ' - ', zuora_product_rate_plan_charge_source.charge_tier)
      END)                                                                                                                      AS product_tier_historical,
      zuora_product_rate_plan_charge_source.product_rate_plan_charge_description,
      zuora_product_rate_plan_source.product_rate_plan_name,
      zuora_product_rate_plan_source.product_rate_plan_category,
      zuora_product_rate_plan_charge_source.is_seat,
      COALESCE(product_charge_overwrite.product_ranking,
      CASE
        WHEN charge_tier = 'Ultimate'
          THEN 3
        WHEN charge_tier = 'Premium'
          THEN 2
        WHEN charge_tier IN ('Bronze', 'Starter')
          THEN 1
        ELSE 0
      END)                                                                                                                      AS product_ranking,
      COALESCE(product_charge_overwrite.product_tier_name,
      CASE
        WHEN
          zuora_product_rate_plan_charge_source.charge_tier = 'Not Applicable'
            THEN 'Not Applicable' 
        WHEN zuora_product_rate_plan_charge_source.charge_deployment_type = 'Dedicated' -- This allows us to differentiate between GitLab.com and Dedicated delivery type for Ultimate tier
            THEN CONCAT(zuora_product_rate_plan_charge_source.charge_deployment_type, ' - ', zuora_product_rate_plan_charge_source.charge_tier) 
        ELSE CONCAT(zuora_product_rate_plan_charge_source.charge_delivery_type, ' - ', zuora_product_rate_plan_charge_source.charge_tier)
      END)                                                                                                                      AS charge_tier,
      COALESCE(product_charge_overwrite.product_delivery_type, zuora_product_rate_plan_charge_source.charge_delivery_type)      AS charge_delivery_type,
      COALESCE(product_charge_overwrite.product_deployment_type, zuora_product_rate_plan_charge_source.charge_deployment_type)  AS charge_deployment_type,
      COALESCE(product_charge_overwrite.product_category, zuora_product_source.category)                                        AS product_category,
      zuora_product_rate_plan_source.effective_start_date::DATE,
      zuora_product_rate_plan_source.effective_end_date::DATE
    FROM zuora_product_rate_plan_charge_source 
    INNER JOIN zuora_product_rate_plan_source 
      ON zuora_product_rate_plan_charge_source.product_rate_plan_id = zuora_product_rate_plan_source.product_rate_plan_id
    INNER JOIN zuora_product_source 
      ON zuora_product_rate_plan_source.product_id = zuora_product_source.product_id
    LEFT JOIN product_charge_overwrite
      ON zuora_product_rate_plan_charge_source.product_rate_plan_charge_id = product_charge_overwrite.product_rate_plan_charge_id

)

SELECT *
FROM final
