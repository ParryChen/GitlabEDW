{{ config(schema='analytics') }}

with base as (

		SELECT 	opportunity_id, 
				reason_for_loss,
				reasons.*
		FROM {{ref('sfdc_opportunity_xf')}},
		lateral flatten(input =>split(reason_for_loss, ';'), outer => true) reasons

)

SELECT  opportunity_id, 
		reason_for_loss,
		value::string as reason_for_loss_unpacked
FROM base