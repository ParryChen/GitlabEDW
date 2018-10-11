WITH zuora_accts AS (

    SELECT *
    FROM {{ ref('zuora_account') }}

),

    zuora_subs AS (

    SELECT *
    FROM {{ ref('zuora_subscription_xf') }}

),

    zuora_rp AS (

    SELECT *
    FROM {{ ref('zuora_rate_plan') }}

),

    zuora_rpc AS (

    SELECT *
    FROM {{ ref('zuora_rate_plan_charge') }}

),

    date_table AS (

     SELECT
      last_day_of_month
     FROM {{ ref('date_details') }}

)

SELECT
      a.account_number,
      s.subscription_name,
      s.subscription_name_slugify,
      s.subscription_slug_for_counting,
      rp.rate_plan_name,
      rpc.rate_plan_charge_name,
      rpc.mrr,
      date_trunc('month', s.subscription_start_date) :: DATE                         AS sub_start_month,
      (date_trunc('month', s.subscription_end_date) - '1 month' :: INTERVAL) :: DATE AS sub_end_month,
      date_trunc('month', rpc.effective_start_date) :: DATE                           AS effective_start_month,
      (date_trunc('month', rpc.effective_end_date) - '1 month' :: INTERVAL) :: DATE   AS effective_end_month,
      date_part('month',age(rpc.effective_end_date, rpc.effective_start_date)) +
          (date_part('year',age(rpc.effective_end_date, rpc.effective_start_date)) * 12) AS month_interval,
      rpc.effective_start_date,
      rpc.effective_end_date,
      s.cohort_month,
      rpc.unit_of_measure,
      rpc.quantity
    FROM zuora_accts a
      LEFT JOIN zuora_subs s ON a.account_id = s.account_id
      LEFT JOIN zuora_rp rp ON rp.subscription_id = s.subscription_id
      LEFT JOIN zuora_rpc rpc ON rpc.rate_plan_id = rp.rate_plan_id
      WHERE rpc.mrr > 0
--      -- The following lines remove rate plan charges that are less than 1 month but not if they're on or span the last day of the month
        AND NOT
                (
                    date_trunc('month', rpc.effective_end_date) :: DATE =
                    date_trunc('month', rpc.effective_start_date) :: DATE
                      AND
                    (
                        rpc.effective_start_date NOT IN (SELECT last_day_of_month FROM date_table)
                          OR
                        rpc.effective_end_date NOT IN (SELECT last_day_of_month FROM date_table)

                    )
                )


