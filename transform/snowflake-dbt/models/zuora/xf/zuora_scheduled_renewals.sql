WITH zuora_accts AS (

SELECT *
FROM {{ref('zuora_account')}}

),

zuora_subscriptions_xf AS (

SELECT *
FROM {{ref('zuora_subscription_xf')}}

),

zuora_rp AS (

SELECT *
FROM {{ref('zuora_rate_plan')}}

),

zuora_rpc AS (

SELECT *
FROM {{ref('zuora_rate_plan_charge')}}

),

date_table AS (

SELECT
last_day_of_month
FROM {{ref('date_details')}}

), base_mrr AS (

      SELECT zuora_accts.account_number,
              zuora_accts.account_name,
              zuora_accts.currency,
              zuora_subscriptions_xf.subscription_name,
              zuora_subscriptions_xf.subscription_status,
              zuora_subscriptions_xf.EXCLUDE_FROM_RENEWAL_REPORT,
              zuora_rp.rate_plan_name,
              zuora_rpc.rate_plan_charge_name,
              zuora_rpc.CHARGE_NUMBER,
              zuora_rpc.mrr,
              zuora_subscriptions_xf.subscription_start_date,
              zuora_rpc.effective_start_date,
              zuora_rpc.effective_end_date,
              date_trunc('month', zuora_rpc.effective_start_date :: DATE)                                      AS effective_start_month,
              date_trunc('month', dateadd('month', -1, zuora_rpc.effective_end_date :: DATE))                  AS effective_end_month
      FROM zuora_accts
      LEFT JOIN zuora_subscriptions_xf ON zuora_accts.account_id = zuora_subscriptions_xf.account_id
      LEFT JOIN zuora_rp ON zuora_rp.subscription_id = zuora_subscriptions_xf.subscription_id
      LEFT JOIN zuora_rpc ON zuora_rpc.rate_plan_id = zuora_rp.rate_plan_id
      WHERE zuora_rpc.mrr > 0
      AND zuora_rpc.tcv > 0
)

SELECT account_number,
account_name,
rate_plan_charge_name,
charge_number,
currency,
effective_start_date,
effective_end_date,
subscription_start_date,
EXCLUDE_FROM_RENEWAL_REPORT,
mrr,
mrr * 12 as arr
FROM base_mrr
WHERE effective_end_month >= effective_start_month
AND subscription_status = 'Active'
AND date_trunc('year', effective_end_date)::DATE = date_trunc('year', CURRENT_DATE)::Date
AND EXCLUDE_FROM_RENEWAL_REPORT != 'Yes'