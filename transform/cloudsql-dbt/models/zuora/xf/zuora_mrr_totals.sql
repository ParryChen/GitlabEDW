{{
  config({
    "materialized":"table",
    "post-hook": [
       "DROP INDEX IF EXISTS {{ this.schema }}.index_zuora_mrr_totals_account_number",
       "CREATE INDEX IF NOT EXISTS index_zuora_mrr_totals_account_number ON {{ this }}(account_number)"
    ]
  })
}}


WITH base_mrr AS (

    SELECT *
    FROM {{ ref('zuora_base_mrr_amortized') }}

),

    trueup_mrr AS (

      SELECT *
      FROM {{ ref('zuora_base_trueups') }}

  ),

    mrr_combined AS (

    SELECT
      account_number,
      subscription_name_slugify,
      subscription_name,
      subscription_slug_for_counting,
      trueup_month AS mrr_month,
      cohort_month,
      cohort_quarter,
      date_part('year', age(trueup_month :: TIMESTAMP, cohort_month :: TIMESTAMP)) * 12 +
      date_part('month', age(trueup_month :: TIMESTAMP, cohort_month :: TIMESTAMP)) as months_since_cohort_start,
      charge_name AS mrr_type,
      mrr
    FROM trueup_mrr

    UNION ALL

    SELECT
      account_number,
      subscription_name_slugify,
      subscription_name,
      subscription_slug_for_counting,
      mrr_month,
      cohort_month,
      cohort_quarter,
      date_part('year', age(mrr_month :: TIMESTAMP, cohort_month :: TIMESTAMP)) * 12 +
      date_part('month', age(mrr_month :: TIMESTAMP, cohort_month :: TIMESTAMP)) as months_since_cohort_start,
      rate_plan_charge_name AS mrr_type,
      mrr
    FROM base_mrr

  )

SELECT *, 
        CASE WHEN mrr_type != 'Trueup' THEN (lag(mrr, 12) over (partition by subscription_slug_for_counting
         order by mrr_month)) ELSE NULL END as mrr_12mo_ago,
      ((DATE_PART('year', date_trunc('quarter', mrr_month)::date::date) - DATE_PART('year', cohort_quarter::date)) * 12 +
      (DATE_PART('month', date_trunc('quarter', mrr_month)::date::date) - DATE_PART('month', cohort_quarter::date)))/3 as quarters_since_cohort_start

FROM mrr_combined