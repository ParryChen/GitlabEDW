with mrr_totals_levelled AS (

	SELECT * FROM {{ref('mrr_totals_levelled')}}

), list AS (

	SELECT subscription_name_slugify AS original_sub, 
			c.value::string AS subscriptions_in_lineage,
			dateadd('year', 1, mrr_month) AS retention_point
	FROM mrr_totals_levelled,
	lateral flatten(input =>split(lineage, ',')) C
	GROUP BY 1, 2, 3

), retention_subs AS (

	SELECT original_sub, 
			retention_point, 
			sum(mrr) AS retention_mrr
	FROM list
	INNER JOIN mrr_totals_levelled AS subs
	ON retention_point = mrr_month
	AND subscriptions_in_lineage = subscription_name_slugify
	GROUP BY 1, 2

), finals AS (

	SELECT retention_subs.retention_mrr AS gross_retention_mrr, 
			least(gross_retention_mrr, mrr) AS net_retention_mrr, 
			mrr_totals_levelled.*
	FROM mrr_totals_levelled
	LEFT JOIN retention_subs
	ON subscription_name_slugify = original_sub
	AND mrr_month = retention_point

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
       mrr_month, 
       mrr, 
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