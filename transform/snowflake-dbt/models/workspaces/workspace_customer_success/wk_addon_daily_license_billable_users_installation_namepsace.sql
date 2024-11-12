{{
  config(
    materialized='table',
    tags=["mnpi_exception"]
  )
}}

{{ simple_cte([
    ('dim_date', 'dim_date'),
    ('dim_installation', 'dim_installation'),
    ('dim_namespace', 'dim_namespace'),
    ('prep_charge_mrr_daily', 'prep_charge_mrr_daily'),
    ('prep_product_detail', 'prep_product_detail'),
    ('dim_subscription', 'dim_suscription')
])}}

installations_namespaces_days AS (

  SELECT
    dim_date.date_actual    AS reporting_date,
    dim_installation.dim_installation_id,
    dim_namespace.dim_namespace_id,
  
    dim_installation.dim_instance_id,
    dim_installation.dim_host_id,
    dim_installation.hostname
  
  
  FROM dim_date
  LEFT JOIN dim_installation
    ON dim_installation.installation_creation_date <= dim_date.date_actual
  LEFT JOIN dim_namespace
    ON dim_namespace.created_at <= dim_date.date_actual
  WHERE dim_namespace.namespace_is_ultimate_parent = TRUE
    AND (dim_installation.dim_installation_id IS NOT NULL OR dim_namespace.dim_namespace_id IS NOT NULL)

), 

zuora_base AS (

  SELECT
    prep_charge_mrr_daily.date_actual                                    AS reporting_date,

    prep_charge_mrr_daily.dim_subscription_id,
    prep_charge_mrr_daily.dim_crm_account_id,
 
    SPLIT_PART(prep_product_detail.product_rate_plan_category, ' - ', 2) AS add_on_name,

    SUM(prep_charge_mrr_daily.quantity)                                  AS license_user_count_zuora
  FROM prep_charge_mrr_daily
  INNER JOIN prep_product_detail
    ON prep_charge_mrr_daily.dim_product_detail_id = prep_product_detail.dim_product_detail_id
  WHERE prep_charge_mrr_daily.subscription_status IN ('Active', 'Cancelled')
    AND prep_product_detail.is_licensed_user = TRUE
    AND prep_product_detail.product_category = 'Add On Services'
    AND add_on_name IN ('GitLab Duo Pro', 'GitLab Duo Enterprise', 'Enterprise Agile Planning')
    AND reporting_date BETWEEN '2024-02-01' AND CURRENT_DATE -- first duo pro arr
)