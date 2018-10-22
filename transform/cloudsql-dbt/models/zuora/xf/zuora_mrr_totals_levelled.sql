with zuora_mrr_totals as (

    SELECT * FROM {{ref('zuora_mrr_totals')}}

), zuora_account as (

    SELECT * FROM {{ref('zuora_account')}}

), sfdc_accounts_xf as (

    SELECT * FROM {{ref('sfdc_accounts_xf')}}

), joined as (

    SELECT zuora_mrr_totals.*,
           sfdc_accounts_xf.ultimate_parent_account_id,
           sfdc_accounts_xf.ultimate_parent_account_name,
           row_number() OVER ( PARTITION BY ultimate_parent_account_id
              ORDER BY cohort_month DESC )              AS sub_row,
           min(cohort_month) OVER (
              PARTITION BY ultimate_parent_account_id)  AS parent_account_cohort_month,
          min(cohort_quarter) OVER (
              PARTITION BY ultimate_parent_account_id)  AS parent_account_cohort_quarter
    FROM zuora_mrr_totals
    LEFT JOIN zuora_account
        ON zuora_account.account_number = zuora_mrr_totals.account_number
    LEFT JOIN sfdc_accounts_xf
        ON sfdc_accounts_xf.account_id = zuora_account.crm_id

)

SELECT *,
      date_part('year', age(mrr_month :: TIMESTAMP, parent_account_cohort_month :: TIMESTAMP)) * 12 +
      date_part('month', age(mrr_month :: TIMESTAMP, parent_account_cohort_month :: TIMESTAMP)) as months_since_parent_cohort_start,
      ((DATE_PART('year', date_trunc('quarter', mrr_month)::date::date) - DATE_PART('year', parent_account_cohort_quarter::date)) * 12 +
      (DATE_PART('month', date_trunc('quarter', mrr_month)::date::date) - DATE_PART('month', parent_account_cohort_quarter::date)))/3 as quarters_since_parent_cohort_start

FROM joined