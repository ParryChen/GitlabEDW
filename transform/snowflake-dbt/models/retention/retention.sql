with mrr_totals_levelled AS (

       SELECT * FROM {{ref('mrr_totals_levelled')}}

), list AS ( --get all the subscription + their lineage + the month we're looking for MRR for (12 month in the future)

       SELECT subscription_name_slugify AS original_sub,
                     c.value::string AS subscriptions_in_lineage,
                     mrr_month as original_mrr_month,
                     dateadd('year', 1, mrr_month) AS retention_month
       FROM mrr_totals_levelled,
       lateral flatten(input =>split(lineage, ',')) C
       GROUP BY 1, 2, 3, 4

), retention_subs AS ( --find which of those subscriptions are real and group them by their sub you're comparing to.

       SELECT original_sub,
               retention_month,
               original_mrr_month,
               sum(mrr) AS retention_mrr
       FROM list
       INNER JOIN mrr_totals_levelled AS subs
       ON retention_month = mrr_month
       AND subscriptions_in_lineage = subscription_name_slugify
       GROUP BY 1, 2, 3

), finals AS (

       SELECT CASE WHEN retention_month IS NULL THEN NULL 
                  ELSE coalesce(retention_subs.retention_mrr, 0) END AS gross_retention_mrr,
              CASE WHEN retention_month IS NULL THEN NULL 
                  ELSE (CASE WHEN gross_retention_mrr > 0 
                            THEN least(gross_retention_mrr, mrr)
                            ELSE 0 END) END AS net_retention_mrr,
              retention_month,
              mrr_totals_levelled.*
       FROM mrr_totals_levelled
       LEFT JOIN retention_subs
       ON subscription_name_slugify = original_sub
       AND retention_subs.original_mrr_month = mrr_totals_levelled.mrr_month

)

SELECT subscription_name,
       subscription_name_slugify,
       subscription_slug_for_counting,
       account_number,
       zuora_account_id,
       zuora_account_name,
       sfdc_account_id,
       sfdc_account_name,
       ultimate_parent_account_id,
       ultimate_parent_account_name,
       dateadd('year', 1, mrr_month) AS retention_month, --THIS IS THE RETENTION MONTH, NOT THE MRR MONTH!!
       mrr as original_mrr,
       net_retention_mrr,
       gross_retention_mrr,
       zuora_subscription_cohort_month,
       zuora_subscription_cohort_quarter,
       months_since_zuora_subscription_cohort_start,
       quarters_since_zuora_subscription_cohort_start,
       zuora_account_cohort_month,
       zuora_account_cohort_quarter,
       months_since_zuora_account_cohort_start,
       quarters_since_zuora_account_cohort_start,
       sfdc_account_cohort_month,
       sfdc_account_cohort_quarter,
       months_since_sfdc_account_cohort_start,
       quarters_since_sfdc_account_cohort_start,
       parent_account_cohort_month,
       parent_account_cohort_quarter,
       months_since_parent_account_cohort_start,
       quarters_since_parent_account_cohort_start
FROM finals