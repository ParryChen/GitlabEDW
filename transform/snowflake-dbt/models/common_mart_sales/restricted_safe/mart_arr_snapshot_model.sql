{{ config({
        "materialized": "incremental",
        "on_schema_change": "sync_all_columns",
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
      mart_arr.*
    FROM mart_arr
    INNER JOIN snapshot_dates
    ON snapshot_dates.date_actual >= mart_arr.dbt_valid_from
    AND snapshot_dates.date_actual < {{ coalesce_to_infinity('mart_arr.dbt_valid_to') }}

-- add in logic to parse out add-ons
), product_additions AS (

  SELECT
    mart_arr_spined.*,
    -- we now have this field in mart_arr, but we will need to retroactively add it to old records.
    COALESCE(product_tier_add_on_name,
      CASE
        WHEN product_tier_name ILIKE '%Premium%' THEN 'Premium'
        WHEN COALESCE(product_rate_plan_charge_name, product_rate_plan_name) ILIKE '%duo%' THEN 'Duo Pro'
        WHEN COALESCE(product_rate_plan_charge_name, product_rate_plan_name) ILIKE '%Success%Plan%Services%' THEN 'Success Plan Services'
        WHEN COALESCE(product_rate_plan_charge_name, product_rate_plan_name) ILIKE '%Dedicate%' THEN 'Dedicated-Ultimate'
        WHEN product_tier_name ILIKE '%Ultimate%' THEN 'Ultimate'
        WHEN COALESCE(product_rate_plan_charge_name, product_rate_plan_name) ILIKE '%Enterprise%Agile%Planning%' THEN 'Enterprise Agile Planning'
        WHEN COALESCE(product_rate_plan_charge_name, product_rate_plan_name) ILIKE '%Gitlab%Storage%' THEN 'Storage'
        WHEN COALESCE(product_rate_plan_charge_name, product_rate_plan_name) ILIKE '%Assigned Support Engineer%' THEN 'Assigned Support Engineer'
        WHEN product_tier_name ILIKE '%Bronze%'
        OR product_tier_name ILIKE '%Starter%' THEN 'Bronze/Starter'
        ELSE 'Others'
      END)
    AS product_tier_add_on_name
    FROM mart_arr_spined

), parent_product_ranking AS (
    SELECT DISTINCT
      DIM_PARENT_CRM_ACCOUNT_ID, 
      arr_month,
    CASE WHEN product_tier_name IN ('Dedicated-Ultimate','Ultimate') THEN 4
      WHEN product_tier_name IN ('Premium') THEN 3
      WHEN product_tier_name IN ('Duo Pro') THEN 2
      WHEN product_tier_name IN ('Bronze/Starter') THEN 1
     ELSE 0
   END                                          AS product_ranking
FROM product_additions

-- add the live parent highest product to the snapshot data, pulling the live version if available
), max_ranking as (
Select 
   DIM_PARENT_CRM_ACCOUNT_ID,
   arr_month,
   MAX(product_ranking) as highest_rank,
   COALESCE(parent_highest_product,
    CASE WHEN highest_rank =4 THEN 'Ultimate'
      WHEN highest_rank =3 THEN 'Premium'
      WHEN highest_rank =2 THEN 'Duo Pro'
      WHEN highest_rank =1 THEN 'Bronze/Starter'
      ELSE 'Others'
    END) 
  AS parent_highest_product
FROM parent_product_ranking
group by 1,2

), final_table AS (

    SELECT
      product_additions.*,
      max_ranking.parent_highest_product
    FROM product_additions
    LEFT JOIN max_ranking
      ON product_additions.arr_month = max_ranking.arr_month
      AND product_additions.dim_parent_crm_account_id = max_ranking.dim_parent_crm_account_id

), final AS (

     SELECT
       {{ dbt_utils.generate_surrogate_key(['snapshot_id', 'primary_key']) }} AS mart_arr_snapshot_id,
       *
     FROM final_table

)

SELECT *
FROM final
