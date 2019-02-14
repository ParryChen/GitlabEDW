with sfdc_opportunity  as (

		SELECT *
		FROM {{ref('sfdc_opportunity_xf')}}

), base as (

		SELECT account_id,
				max(CLOSE_DATE) as close_date
		FROM sfdc_opportunity
		WHERE close_date < CURRENT_DATE
		AND is_won = True
		AND stage_is_closed = True
    	GROUP BY 1

), xf as (

		SELECT base.*, 
				max(sfdc_opportunity.incremental_acv) as incremental_acv
		FROM base
		LEFT JOIN sfdc_opportunity
		ON sfdc_opportunity.account_id = base.account_id
		AND sfdc_opportunity.close_date::date = base.close_date::date
		GROUP BY 1, 2

), final as (

		SELECT *, 
			CASE WHEN incremental_acv < 5000 THEN '1 - Small (<5k)'
        		WHEN incremental_acv < 25000 THEN '2 - Medium (5k - 25k)'
        		WHEN incremental_acv < 100000 THEN '3 - Big (25k - 100k)'
        		WHEN incremental_acv >= 100000 THEN '4 - Jumbo (>100k)'
        	ELSE '5 - Unknown' END AS deal_size
		FROM xf

)

SELECT *
FROM final