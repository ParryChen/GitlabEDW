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
    ('dim_subscription', 'dim_subscription'),
    ('prep_seat_link_installation_daily', 'prep_seat_link_installation_daily'),
    ('fct_ping_instance', 'fct_ping_instance')
])}}

, installations_namespaces_days AS (

  SELECT
    dim_date.date_actual    AS reporting_date,
    dim_installation.dim_installation_id,
    dim_namespace.dim_namespace_id,

    dim_installation.dim_instance_id,
    dim_installation.dim_host_id,
    dim_installation.host_name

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
    dim_subscription.namespace_id                                        AS dim_namespace_id,

    SPLIT_PART(prep_product_detail.product_rate_plan_category, ' - ', 2) AS add_on_name,

    SUM(prep_charge_mrr_daily.quantity)                                  AS license_user_count_zuora
  FROM prep_charge_mrr_daily
  INNER JOIN prep_product_detail
    ON prep_charge_mrr_daily.dim_product_detail_id = prep_product_detail.dim_product_detail_id
  LEFT JOIN dim_subscription
    ON dim_subscription.dim_subscription_id = prep_charge_mrr_daily.dim_subscription_id
  WHERE prep_charge_mrr_daily.subscription_status IN ('Active', 'Cancelled')
    AND prep_product_detail.is_licensed_user = TRUE
    AND prep_product_detail.product_category = 'Add On Services'
    AND add_on_name IN ('GitLab Duo Pro', 'GitLab Duo Enterprise')
    AND reporting_date BETWEEN '2024-02-01' AND CURRENT_DATE -- first duo pro arr
  GROUP BY ALL
),

duo_pro_zuora_dotcom AS (

  SELECT
    *
  FROM zuora_base
  WHERE add_on_name = 'GitLab Duo Pro'

),

duo_ent_zuora_dotcom AS (

  SELECT
    *
  FROM zuora_base
  WHERE add_on_name = 'GitLab Duo Enterprise'

),

duo_pro_seat_link AS (

  SELECT
    *
  FROM prep_seat_link_installation_daily
  WHERE add_on_type = 'GitLab Duo Pro'

),

duo_ent_seat_link AS (

  SELECT
    *
  FROM prep_seat_link_installation_daily
  WHERE add_on_type = 'GitLab Duo Enterprise'

),

duo_pro_ent_service_ping AS (

  SELECT
    DATE_TRUNC('DAY', ping_created_at) AS reporting_date,
    dim_installation_id,
    duo_pro_purchased_seats,
    duo_pro_assigned_seats,
    duo_enterprise_purchased_seats,
    duo_enterprise_assigned_seats
  FROM fct_ping_instance
  WHERE duo_pro_purchased_seats IS NOT NULL
     OR duo_pro_assigned_seats IS NOT NULL
     OR duo_enterprise_purchased_seats IS NOT NULL
     OR duo_enterprise_assigned_seats IS NOT NULL

),

joined AS (

  SELECT
    installations_namespaces_days.reporting_date,
    installations_namespaces_days.dim_installation_id,
    installations_namespaces_days.dim_namespace_id,

    installations_namespaces_days.dim_instance_id,
    installations_namespaces_days.dim_host_id,
    installations_namespaces_days.host_name,

    -- Duo Pro Zuora
    duo_pro_zuora_dotcom.license_user_count_zuora AS duo_pro_license_users_zuora,

    -- Duo Pro Seat Link
    duo_pro_seat_link.addon_purchased_seats AS duo_pro_license_users_seat_link,
    duo_pro_seat_link.addon_assigned_seats AS duo_pro_billable_users_seat_link,

    -- Duo Pro Service Ping
    duo_pro_ent_service_ping.duo_pro_purchased_seats AS duo_pro_license_users_service_ping,
    duo_pro_ent_service_ping.duo_pro_assigned_seats AS duo_pro_billable_users_service_ping,

    -- Duo Enterprise Zuora
    duo_ent_zuora_dotcom.license_user_count_zuora AS duo_enterprise_license_users_zuora,

    -- Duo Enterprise Seat Link
    duo_ent_seat_link.addon_purchased_seats AS duo_enterprise_license_users_seat_link,
    duo_ent_seat_link.addon_assigned_seats AS duo_enterprise_billable_users_seat_link,

    -- Duo Enterprise Service Ping
    duo_pro_ent_service_ping.duo_enterprise_purchased_seats AS duo_enterprise_license_users_service_ping,
    duo_pro_ent_service_ping.duo_enterprise_assigned_seats AS duo_enterprise_billable_users_service_ping

  FROM installations_namespaces_days
  LEFT JOIN duo_pro_seat_link
    ON duo_pro_seat_link.dim_installation_id = installations_namespaces_days.dim_installation_id
    AND duo_pro_seat_link.report_date = installations_namespaces_days.reporting_date
  LEFT JOIN duo_ent_seat_link
    ON duo_ent_seat_link.dim_installation_id = installations_namespaces_days.dim_installation_id
    AND duo_ent_seat_link.report_date = installations_namespaces_days.reporting_date
  LEFT JOIN duo_pro_ent_service_ping
    ON duo_pro_ent_service_ping.dim_installation_id = installations_namespaces_days.dim_installation_id
    AND duo_pro_ent_service_ping.reporting_date = installations_namespaces_days.reporting_date
  LEFT JOIN duo_pro_zuora_dotcom
    ON duo_pro_zuora_dotcom.dim_namespace_id = installations_namespaces_days.dim_namespace_id
    AND duo_pro_zuora_dotcom.reporting_date = installations_namespaces_days.reporting_date
  LEFT JOIN duo_ent_zuora_dotcom
    ON duo_ent_zuora_dotcom.dim_namespace_id = installations_namespaces_days.dim_namespace_id
    AND duo_ent_zuora_dotcom.reporting_date = installations_namespaces_days.reporting_date

-- Only show records where the installation/namespace has at least one non-null value.
-- This filters out days that come after the installation/namespace was created, but
-- the addon was not available or had not been purchased.
WHERE duo_pro_seat_link.dim_installation_id IS NOT NULL
  OR duo_ent_seat_link.dim_installation_id IS NOT NULL
  OR duo_pro_ent_service_ping.dim_installation_id IS NOT NULL
  OR duo_pro_zuora_dotcom.dim_namespace_id IS NOT NULL
  OR duo_ent_zuora_dotcom.dim_namespace_id IS NOT NULL

)

SELECT
  *
FROM joined
