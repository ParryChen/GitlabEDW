with base as (

	SELECT *
	FROM {{ ref('zuora_subscription_intermediate') }}

), source as (

	SELECT distinct base.subscription_name_slugify as zuora_renewal_subscription_name_slugify, 
			null as subscription_name_slugify
	FROM base
	LEFT JOIN base b 
	ON base.zuora_renewal_subscription_name_slugify = b.subscription_name_slugify
	WHERE b.subscription_name_slugify IS NOT NULL

	UNION ALL

	SELECT zuora_renewal_subscription_name_slugify, 
			subscription_name_slugify
	FROM base 
	WHERE zuora_renewal_subscription_name_slugify IS NOT NULL

), subs_with_top_parent_id as (

	{{parent_details(
	      table = "source",
	      entity_id_column_name = "zuora_renewal_subscription_name_slugify",
	      parent_id_column_name = "subscription_name_slugify",
	)}}

)

SELECT *
FROM subs_with_top_parent_id
GROUP BY 1, 2, 3, 4
