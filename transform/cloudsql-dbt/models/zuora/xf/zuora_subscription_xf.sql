WITH zuora_subs AS (

    SELECT
        *,
        row_number()
        OVER (
          PARTITION BY
            subscription_name,
            version
          ORDER BY updated_date DESC )
    FROM {{ ref('zuora_subscription') }}
     /*
      The partition deduplicates the subscriptions when there are
      more than one version at the same time.
      See account_id = '2c92a0fc55a0dc530155c01a026806bd' for
      an example.
     */

),

    renewal_subs AS (

    SELECT
      zuora_renewal_subscription_name_slugify       AS renewal_subscription_slug,
      subscription_name_slugify                     AS parent_subscription_slug,
      min(subscription_start_date)                  AS renewal_subscription_start_date
    FROM zuora_subs
    WHERE zuora_renewal_subscription_name_slugify IS NOT NULL
    GROUP BY 1, 2

)
-- need to create a slug, ultimate parent slug cte and join on that for counting

SELECT
  z.*,
  coalesce(parent_subscription_slug, subscription_name_slugify) AS subscription_slug_for_counting,
  -- Dates
  date_trunc('month', z.subscription_start_date) :: DATE                         AS subscription_start_month,
  (date_trunc('month', z.subscription_end_date) - '1 month' :: INTERVAL) :: DATE AS subscription_end_month,

  -- This properly links a subscription to its renewal so that future subscriptions inherit the proper cohorts.
  CASE
  WHEN z.effective_start_date < r.renewal_subscription_start_date
    THEN date_trunc('month', z.effective_start_date) :: DATE
  ELSE date_trunc('month', coalesce(r.renewal_subscription_start_date,z.effective_start_date)) :: DATE END        AS cohort_month,

  CASE
  WHEN z.effective_start_date < r.renewal_subscription_start_date
    THEN date_trunc('quarter', z.effective_start_date) :: DATE
  ELSE date_trunc('quarter', coalesce(r.renewal_subscription_start_date,z.effective_start_date)) :: DATE END      AS cohort_quarter,

  CASE
  WHEN z.effective_start_date < r.renewal_subscription_start_date
    THEN date_trunc('year', z.effective_start_date) :: DATE
  ELSE date_trunc('year', coalesce(r.renewal_subscription_start_date,z.effective_start_date)) :: DATE END         AS cohort_year

FROM zuora_subs z
  LEFT JOIN renewal_subs r ON r.renewal_subscription_slug = z.subscription_name_slugify
  LEFT JOIN renewal_subs c ON
WHERE z.subscription_status IN ('Active', 'Cancelled')
  AND z.row_number = 1
