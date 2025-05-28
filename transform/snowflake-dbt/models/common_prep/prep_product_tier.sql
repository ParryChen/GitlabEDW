WITH product_tier_mapping AS (
    
    SELECT DISTINCT 
      product_tier_historical                                   AS product_tier_historical,
      charge_tier                                               AS product_tier,
      charge_delivery_type                                      AS product_delivery_type,
      charge_deployment_type                                    AS product_deployment_type,
      product_ranking       
    FROM {{ ref('map_product_tier_charge') }}
     WHERE charge_tier != 'Not Applicable'

     UNION ALL 

----Logic for handling Not Applicable Tier IDs
    SELECT 
      'Not Applicable'                                          AS product_tier_historical,
      charge_tier                                               AS product_tier,
      LISTAGG(DISTINCT charge_delivery_type,', ')               AS product_delivery_type_na,
      LISTAGG(DISTINCT charge_deployment_type,', ')             AS product_deployment_type_na,
      product_ranking          
    FROM {{ ref('map_product_tier_charge') }}
     WHERE charge_tier = 'Not Applicable'
    GROUP BY product_tier_historical, charge_tier, product_ranking
    

), mapping AS (

    SELECT DISTINCT 
      product_tier_historical,
      product_tier_historical                                       AS product_tier, -- this is duplicated for historical reasons
      product_delivery_type,
      product_deployment_type,
      product_ranking
    FROM product_tier_mapping
    
    UNION ALL
    
    SELECT
      'SaaS - Free'                                                 AS product_tier_historical,
      'SaaS - Free'                                                 AS product_tier,
      'SaaS'                                                        AS product_delivery_type,
      'GitLab.com'                                                  AS product_deployment_type,
      0                                                             AS product_ranking
    
    UNION ALL
    
    SELECT
      'Self-Managed - Free'                                         AS product_tier_historical,
      'Self-Managed - Free'                                         AS product_tier,
      'Self-Managed'                                                AS product_delivery_type,
      'Self-Managed'                                                AS product_deployment_type,
      0                                                             AS product_ranking
  
    UNION ALL
    
    SELECT
      'SaaS - Trial: Gold'                                          AS product_tier_historical,
      'SaaS - Trial: Ultimate'                                      AS product_tier,
      'SaaS'                                                        AS product_delivery_type,
      'GitLab.com'                                                  AS product_deployment_type,
      0                                                             AS product_ranking
  
    UNION ALL
    
    SELECT
      'Self-Managed - Trial: Ultimate'                              AS product_tier_historical,
      'Self-Managed - Trial: Ultimate'                              AS product_tier,
      'Self-Managed'                                                AS product_delivery_type,
      'Self-Managed'                                                AS product_deployment_type,
      0                                                             AS product_ranking

     UNION ALL

    SELECT
      'SaaS - Silver'                                               AS product_tier_historical,
      'SaaS - Premium'                                              AS product_tier,
      'SaaS'                                                        AS product_delivery_type,
      'GitLab.com'                                                  AS product_deployment_type,
      2                                                             AS product_ranking

     UNION ALL

    SELECT
      'SaaS - Gold'                                                 AS product_tier_historical,
      'SaaS - Ultimate'                                             AS product_tier,
      'SaaS'                                                        AS product_delivery_type,
      'GitLab.com'                                                  AS product_deployment_type,
      3                                                             AS product_ranking 

), final AS (

  SELECT
    {{ dbt_utils.generate_surrogate_key(['product_tier_historical']) }}      AS dim_product_tier_id,
    product_tier_historical,
    SPLIT_PART(product_tier_historical, ' - ', -1)                  AS product_tier_historical_short,
    product_tier                                                    AS product_tier_name,
    SPLIT_PART(product_tier, ' - ', -1)                             AS product_tier_name_short,
    product_delivery_type,
    product_deployment_type,
    product_ranking
  FROM mapping
  
  UNION ALL
  
  SELECT
    MD5('-1')                                                       AS dim_product_tier_id,
    '(Unknown Historical Tier)'                                     AS product_tier_historical,
    '(Unknown Historical Tier Name)'                                AS product_tier_historical_short,
    '(Unknown Tier)'                                                AS product_tier_name,
    '(Unknown Tier Name)'                                           AS product_tier_name_short,
    '(Unknown Delivery Type)'                                       AS product_delivery_type,
    '(Unknown Deployment Type)'                                     AS product_deployment_type,
    -1                                                              AS product_ranking

)


SELECT *
FROM final
