with subscription_intermediate as (
	
	SELECT * FROM {{ref('zuora_subscription_intermediate')}}

), zuora_sub_parent_id as (
	
	SELECT * FROM {{ref('zuora_sub_parent_id')}}

)

SELECT subscription_intermediate.SUBSCRIPTION_ID,
		subscription_intermediate.SUBSCRIPTION_NAME,
		subscription_intermediate.SUBSCRIPTION_NAME_SLUGIFY,
		subscription_intermediate.ACCOUNT_ID,
		subscription_intermediate.CREATOR_ACCOUNT_ID,
		subscription_intermediate.CREATOR_INVOICE_OWNER_ID,
		subscription_intermediate.INVOICE_OWNER_ID,
		subscription_intermediate.SFDC_OPPORTUNITY_ID,
		subscription_intermediate.ORIGINAL_ID,
		subscription_intermediate.PREVIOUS_SUBSCRIPTION_ID,
		subscription_intermediate.SFDC_RECURLY_ID,
		subscription_intermediate.CPQ_BUNDLE_JSON_ID,
		subscription_intermediate.SUBSCRIPTION_STATUS,
		subscription_intermediate.AUTO_RENEW,
		subscription_intermediate.VERSION,
		subscription_intermediate.TERM_TYPE,
		subscription_intermediate.NOTES,
		subscription_intermediate.IS_INVOICE_SEPARATE,
		subscription_intermediate.CURRENT_TERM,
		subscription_intermediate.CURRENT_TERM_PERIOD_TYPE,
		subscription_intermediate.SFDC_CLICK_THROUGH_EULA_REQUIRED,
		subscription_intermediate.SFDC_END_CUSTOMER_DETAILS,
		subscription_intermediate.CANCELLED_DATE,
		subscription_intermediate.CONTRACT_ACCEPTANCE_DATE,
		subscription_intermediate.CONTRACT_EFFECTIVE_DATE,
		subscription_intermediate.INITIAL_TERM,
		subscription_intermediate.INITIAL_TERM_PERIOD_TYPE,
		subscription_intermediate.TERM_END_DATE,
		subscription_intermediate.TERM_START_DATE,
		subscription_intermediate.SUBSCRIPTION_END_DATE,
		subscription_intermediate.SUBSCRIPTION_START_DATE,
		subscription_intermediate.SERVICE_ACTIVIATION_DATE,
		subscription_intermediate.OPPORTUNITY_CLOSE_DATE,
		subscription_intermediate.ORIGINAL_CREATED_DATE,
		subscription_intermediate.OPPORTUNITY_NAME,
		subscription_intermediate.SFDC_PURCHASE_ORDER,
		subscription_intermediate.QUOTE_BUSINESS_TYPE,
		subscription_intermediate.QUOTE_NUMBER,
		subscription_intermediate.QUOTE_TYPE,
		subscription_intermediate.RENEWAL_SETTING,
		subscription_intermediate.ZUORA_RENEWAL_SUBSCRIPTION_NAME,
		subscription_intermediate.ZUORA_RENEWAL_SUBSCRIPTION_NAME_SLUGIFY,
		subscription_intermediate.RENEWAL_TERM,
		subscription_intermediate.RENEWAL_TERM_PERIOD_TYPE,
		subscription_intermediate.EXCLUDE_FROM_RENEWAL_REPORT,
		subscription_intermediate.UPDATED_BY_ID,
		subscription_intermediate.UPDATED_DATE,
		subscription_intermediate.CREATED_BY_ID,
		subscription_intermediate.CREATED_DATE,
		subscription_intermediate.SUB_ROW,
		coalesce(zuora_sub_parent_id.top_parent_subscription_slug, subscription_intermediate.SUBSCRIPTION_NAME_SLUGIFY) AS subscription_slug_for_counting,
		subscription_intermediate.SUBSCRIPTION_START_MONTH,
		subscription_intermediate.SUBSCRIPTION_END_MONTH,
		subscription_intermediate.COHORT_MONTH,
		subscription_intermediate.COHORT_QUARTER,
		subscription_intermediate.COHORT_YEAR
FROM subscription_intermediate
LEFT JOIN zuora_sub_parent_id
ON subscription_intermediate.SUBSCRIPTION_NAME_SLUGIFY=zuora_sub_parent_id.SUBSCRIPTION_NAME_SLUGIFY
