WITH base_mrr AS (

    SELECT *
    FROM {{ ref('zuora_base_mrr_amortized') }}

),

    trueup_mrr AS (

      SELECT *
      FROM {{ ref('zuora_trueups_mrr_amortized') }}

  ),

    mrr_combined AS (

    SELECT
      account_number,
      subscription_name_slugify,
      subscription_name,
      mrr_month,
      cohort_month,
      charge_name AS mrr_type,
      mrr
    FROM trueup_mrr

    UNION ALL

    SELECT
      account_number,
      subscription_name_slugify,
      subscription_name,
      mrr_month,
      cohort_month,
      rate_plan_charge_name AS mrr_type,
      mrr
    FROM base_mrr

  )

SELECT *
FROM mrr_combined