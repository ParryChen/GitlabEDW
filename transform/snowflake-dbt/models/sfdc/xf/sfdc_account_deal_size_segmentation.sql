with sfdc_opportunity_xf  as (

		SELECT *
		FROM {{ref('sfdc_opportunity_xf')}}

), filtered as (

		SELECT account_id,
				max(CLOSE_DATE) as close_date
		FROM sfdc_opportunity_xf
		WHERE close_date < CURRENT_DATE
		AND is_won = True
		AND stage_is_closed = True
    	GROUP BY 1

), xf as (

		SELECT filtered.*, 
				max(sfdc_opportunity_xf.incremental_acv) as incremental_acv
		FROM filtered
		LEFT JOIN sfdc_opportunity_xf
		ON sfdc_opportunity_xf.account_id = filtered.account_id
		AND sfdc_opportunity_xf.close_date::date = filtered.close_date::date
		GROUP BY 1, 2

), final as (

		SELECT *, 
		        {{sfdc_deal_size('incremental_acv', 'deal_size')}}
		FROM xf

)

SELECT *
FROM final