{{ config({
    "schema": "analytics",
    "post-hook": "grant select on {{this}} to role reporter"
    })
}}

WITH zuora_subscription AS (

    SELECT *
    FROM {{ ref('zuora_subscription') }}

), zuora_rate_plan AS (

    SELECT *
    FROM {{ ref('zuora_rate_plan') }}

), zuora_rate_plan_charge AS (

    SELECT *
    FROM {{ ref('zuora_rate_plan_charge') }}

), zuora_invoice AS (

    SELECT *
    FROM {{ ref('zuora_invoice') }}
    WHERE status = 'Posted' -- posted is important!

), zuora_invoice_item AS (

    SELECT *,
          date_trunc('month', service_start_date) :: DATE AS service_month -- use current month
    FROM {{ ref('zuora_invoice_item') }}

), sub_months AS (

    SELECT
      account_number,
      cohort_month,
      cohort_quarter,
      subscription_name,
      subscription_name_slugify,
      oldest_subscription_in_cohort,
      lineage
    FROM {{ ref('zuora_base_mrr') }}
    GROUP BY 1, 2, 3, 4, 5, 6, 7

), charges as (

       SELECT
             zuora_subscription.subscription_name,
             zuora_subscription.subscription_name_slugify,
             zuora_invoice.invoice_number,
             zuora_invoice_item.*
       FROM zuora_invoice_item
       INNER JOIN zuora_invoice
       ON zuora_invoice.invoice_id = zuora_invoice_item.invoice_id
       LEFT JOIN zuora_rate_plan_charge
       ON zuora_rate_plan_charge.rate_plan_charge_id = zuora_invoice_item.rate_plan_charge_id
       LEFT JOIN zuora_rate_plan
       ON zuora_rate_plan_charge.rate_plan_id = zuora_rate_plan.rate_plan_id
       LEFT JOIN zuora_subscription
       ON zuora_rate_plan.subscription_id = zuora_subscription.subscription_id
  )

SELECT

  sub_months.*,
  charges.service_month,
  charges.invoice_number,
  {{ dbt_utils.star(from=ref('zuora_invoice_item'), except=["SUBSCRIPTION_NAME", "SUBSCRIPTION_NAME_SLUGIFY"]) }}
FROM charges
LEFT JOIN sub_months
ON charges.subscription_name_slugify = sub_months.subscription_name_slugify
WHERE sub_months.cohort_month IS NOT NULL
