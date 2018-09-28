WITH  date_table AS (

     SELECT
      date_actual
     FROM {{ ref('date_details') }}
     WHERE day_of_month = 1

),

     sub_months AS (

    SELECT
      account_number,
      cohort_month,
      subscription_name,
      subscription_name_slugify
    FROM {{ ref('zuora_base_mrr') }}
    GROUP BY 1, 2, 3, 4
),

    trueup_info AS (

    SELECT
      mr.account_number,
      mr.subscription_name,
      t.subscription_name_slugify,
      t.charge_name,
      t.charge_amount,
      t.trueup_month,
      mr.cohort_month,
      CASE
      WHEN (date_part('year', age(t.trueup_month, mr.cohort_month)) * 12) + date_part('month', age(t.trueup_month, mr.cohort_month)) <= 12
        THEN mr.cohort_month
      ELSE trueup_month END                 AS trueup_amortize_start_month
    FROM {{ ref('zuora_base_trueups') }} t
      LEFT JOIN sub_months mr ON t.subscription_name_slugify = mr.subscription_name_slugify
    WHERE mr.cohort_month IS NOT NULL -- will need to think about why there are null ones and how to handle it - might not matter for MRR?

)

SELECT
  b.account_number,
  b.subscription_name,
  b.subscription_name_slugify,
  b.charge_name,
  b.charge_amount, -- IN reality, this is ARR
  b.charge_amount / 12 AS mrr, -- Assume divide by 12 to get mrr
  b.trueup_amortize_start_month,
  b.cohort_month,
  m.date_actual AS mrr_month
FROM trueup_info b
  LEFT JOIN LATERAL (
            SELECT date_actual
            FROM date_table d
                  WHERE d.date_actual BETWEEN b.trueup_amortize_start_month AND b.trueup_amortize_start_month + '12 month' :: INTERVAL
            ) m ON TRUE