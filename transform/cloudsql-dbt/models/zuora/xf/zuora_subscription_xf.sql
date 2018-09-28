WITH zuora_subs AS (

    SELECT *
    FROM {{ ref('zuora_subscription') }}

)


SELECT
    *,

    -- Dates
  date_trunc('month',subscription_start_date)::DATE                         as subscription_start_month,
  (date_trunc('month',subscription_end_date) - '1 month'::INTERVAL)::DATE   as subscription_end_month,
  date_trunc('month', subscription_start_date)::date                        as cohort_month,
  date_trunc('quarter', subscription_start_date)::date                      as cohort_quarter,
  date_trunc('year', subscription_start_date)::date                         as cohort_year

FROM zuora_subs
WHERE subscription_status in ('Active','Cancelled')
