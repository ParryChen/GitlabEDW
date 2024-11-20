{{ config({
        "materialized": "incremental",
        "unique_key": "mart_arr_snapshot_id",
        "tags": ["edm_snapshot", "arr_snapshots"]
    })
}}

/* grain: one record per subscription, product per month */
WITH snapshot_dates AS (

    SELECT *
    FROM {{ ref('dim_date') }}
    WHERE date_actual >= '2020-03-01'
    AND date_actual <= CURRENT_DATE {% if is_incremental() %}

    -- this filter will only be applied on an incremental run
    AND date_id > (SELECT max(snapshot_id) FROM {{ this }})

    {% endif %}

), mart_arr AS (

    SELECT *
    FROM {{ ref('prep_mart_arr_snapshot_base') }}

), mart_arr_spined AS (

    SELECT
      snapshot_dates.date_id     AS snapshot_id,
      snapshot_dates.date_actual AS snapshot_date,
      mart_arr.*,

      --CASE statements to modify dimensions
      CASE
        WHEN product_name ILIKE '%Premium%' THEN 'Premium'
        WHEN COALESCE(product_rate_plan_charge_name, product_rate_plan_name) ILIKE '%duo%' 
          THEN 'Duo Pro'
        WHEN COALESCE(product_rate_plan_charge_name, product_rate_plan_name) ILIKE '%Success%Plan%Services%' 
          THEN 'Success Plan Services'
        WHEN COALESCE(product_rate_plan_charge_name, product_rate_plan_name) ILIKE '%Dedicate%' 
          THEN 'Dedicated-Ultimate'
        WHEN product_name ILIKE '%Ultimate%' THEN 'Ultimate'
        WHEN COALESCE(product_rate_plan_charge_name, product_rate_plan_name) ILIKE '%Enterprise%Agile%Planning%' 
          THEN 'Enterprise Agile Planning'
              WHEN COALESCE(product_rate_plan_charge_name, product_rate_plan_name) ILIKE '%Gitlab%Storage%' 
          THEN 'Storage'
        WHEN COALESCE(product_rate_plan_charge_name, product_rate_plan_name) ILIKE '%Assigned Support Engineer%' 
          THEN 'Assigned Support Engineer'
        WHEN product_name ILIKE '%Bronze%'
          OR product_tier_name ILIKE '%Starter%' 
          THEN 'Bronze/Starter'
        ELSE 'Others'
      END AS product_name_modified,
  CASE WHEN product_delivery_type = 'Not Applicable'
      THEN
        (CASE WHEN product_rate_plan_name LIKE 'SaaS%' THEN 'SaaS'
          WHEN product_rate_plan_name LIKE 'Self-Managed%' THEN 'Self-Managed'
          WHEN product_rate_plan_name LIKE 'Dedicated%' THEN 'SaaS'
        END)
    ELSE product_delivery_type END                                                          AS product_delivery_type_modified
    
    FROM mart_arr
    INNER JOIN snapshot_dates
    ON snapshot_dates.date_actual >= mart_arr.dbt_valid_from
    AND snapshot_dates.date_actual < {{ coalesce_to_infinity('mart_arr.dbt_valid_to') }}

), segment_ranking AS (

  SELECT
    dim_parent_crm_account_id,
    (CASE WHEN parent_crm_account_sales_segment = 'Large' THEN 4
      WHEN parent_crm_account_sales_segment = 'Mid-Market' THEN 3
      WHEN parent_crm_account_sales_segment = 'SMB' THEN 2
      WHEN parent_crm_account_sales_segment = 'PubSec' THEN 1
    END) AS segment_ranking
  FROM mart_arr_spined

), segment_maxed AS (

  SELECT
    dim_parent_crm_account_id,
    MAX(segment_ranking) AS segment_ranked,
    (CASE WHEN segment_ranked = 4 THEN 'Large'
      WHEN segment_ranked = 3 THEN 'Mid-Market'
      WHEN segment_ranked = 2 THEN 'SMB'
      WHEN segment_ranked = 1 THEN 'PubSec'
    END)                                           AS segment
  FROM segment_ranking
  GROUP BY 1

), final AS (

     SELECT
       {{ dbt_utils.generate_surrogate_key(['snapshot_id', 'primary_key']) }} AS mart_arr_snapshot_id,
       mart_arr_spined.*,
       segment_maxed.segment AS segment_modified
     FROM mart_arr_spined
     LEFT JOIN segment_maxed
      ON mart_arr_spined.dim_parent_crm_account_id = segment_maxed.dim_parent_crm_account_id

)


SELECT *
FROM final
