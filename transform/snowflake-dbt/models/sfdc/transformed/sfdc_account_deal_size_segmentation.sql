with sfdc_opportunity  as (

		SELECT *
		FROM {{ref('sfdc_opportunity_xf')}}

), base as (

		SELECT account_id, 
				max(CLOSE_DATE::date) as close_date 
		FROM sfdc_opportunity
		WHERE close_date < CURRENT_DATE
		AND is_won = True
		AND stage_is_closed = True
		GROUP BY 1

)

SELECT base.*, 
		sfdc_opportunity.incremental_acv, 
		sfdc_opportunity.deal_size
FROM base
LEFT JOIN sfdc_opportunity
ON sfdc_opportunity.ACCOUNT_ID = base.account_id
AND sfdc_opportunity.close_date::date = base.close_date::date