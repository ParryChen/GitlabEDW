WITH zuora_subs AS (

    SELECT *
    FROM {{ ref('zuora_subscription') }}

)


SELECT
    *,
  date_trunc('month', subscription_start_date)::date    as cohort_month,
  date_trunc('quarter', subscription_start_date)::date  as cohort_quarter,
  date_trunc('year', subscription_start_date)::date     as cohort_year

FROM zuora_subs