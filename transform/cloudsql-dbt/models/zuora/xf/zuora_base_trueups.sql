WITH zuora_accts AS (

    SELECT *
    FROM {{ ref('zuora_account') }}

),

    zuora_subs AS (

    SELECT *
    FROM {{ ref('zuora_subscription') }}

),

    zuora_rp AS (

    SELECT *
    FROM {{ ref('zuora_rate_plan') }}

),

    zuora_rpc AS (

    SELECT *
    FROM {{ ref('zuora_rate_plan_charge') }}
    WHERE rate_plan_charge_name ~ 'Trueup'

),

    zuora_i AS (

    SELECT *
    FROM {{ ref('zuora_invoice') }}
    WHERE status = 'Posted' -- posted is important!

),

    date_table AS (

     SELECT
      last_day_of_month
     FROM {{ ref('date_details') }}

),

    zuora_ii AS (

    SELECT
      *,
    CASE -- returns previous month, unless it's the end of the month, then returns current month
      WHEN service_start_date IN
        (SELECT last_day_of_month FROM date_table)
        THEN date_trunc('month', service_start_date) :: DATE
      ELSE
        date_trunc('month', service_start_date) :: DATE  END AS trueup_month -- use current month
    FROM {{ ref('zuora_invoice_item') }}
    WHERE charge_name ~ 'Trueup'

)


SELECT
  s.subscription_name,
  s.subscription_name_slugify,
  s.subscription_name_slugify || '-' || ii.trueup_month :: TEXT as slug_and_date,
  ii.trueup_month,
  ii.invoice_item_id,
  ii.charge_name,
  ii.service_start_date,

  ii.charge_amount -- Only need the charge_amount, for trueups, quantity* unit price always matches to 2 decimals
FROM zuora_ii ii
  JOIN zuora_i i ON i.invoice_id = ii.invoice_id
  LEFT JOIN zuora_rpc rpc ON rpc.rate_plan_charge_id = ii.rate_plan_charge_id
  INNER JOIN zuora_rp rp ON rpc.rate_plan_id = rp.rate_plan_id
  LEFT JOIN zuora_subs s ON rp.subscription_id = s.subscription_id

