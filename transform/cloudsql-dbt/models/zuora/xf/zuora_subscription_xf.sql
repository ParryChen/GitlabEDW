WITH zuora_subs AS (

    SELECT *
    FROM {{ ref('zuora_subscription') }}

),

    renewal_subs AS (

    SELECT
      zuora_renewal_subscription_name_slugify       AS renewal_subscription_slug,
      min(subscription_start_date)                  AS renewal_subscription_start_date
    FROM zuora_subs
    WHERE zuora_renewal_subscription_name_slugify IS NOT NULL
    GROUP BY 1

)


SELECT
  z.*,

  -- Dates
  date_trunc('month', z.subscription_start_date) :: DATE                         AS subscription_start_month,
  (date_trunc('month', z.subscription_end_date) - '1 month' :: INTERVAL) :: DATE AS subscription_end_month,

  -- This properly links a subscription to its renewal so that future subscriptions inherit the proper cohorts.
  CASE
  WHEN z.subscription_start_date < r.renewal_subscription_start_date
    THEN date_trunc('month', z.subscription_start_date) :: DATE
  ELSE date_trunc('month', coalesce(r.renewal_subscription_start_date,z.subscription_start_date)) :: DATE END        AS cohort_month,

  CASE
  WHEN z.subscription_start_date < r.renewal_subscription_start_date
    THEN date_trunc('quarter', z.subscription_start_date) :: DATE
  ELSE date_trunc('quarter', coalesce(r.renewal_subscription_start_date,z.subscription_start_date)) :: DATE END      AS cohort_quarter,

  CASE
  WHEN z.subscription_start_date < r.renewal_subscription_start_date
    THEN date_trunc('year', z.subscription_start_date) :: DATE
  ELSE date_trunc('year', coalesce(r.renewal_subscription_start_date,z.subscription_start_date)) :: DATE END         AS cohort_year

FROM zuora_subs z
  LEFT JOIN renewal_subs r ON r.renewal_subscription_slug = z.subscription_name_slugify
WHERE z.subscription_status IN ('Active', 'Cancelled')
