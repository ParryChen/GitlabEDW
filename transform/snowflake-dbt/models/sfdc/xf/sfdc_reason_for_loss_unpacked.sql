{{ config({
    "schema": "analytics",
    "post-hook": "grant select on {{this}} to role reporter"
    })
}}


WITH opps AS (

	SELECT *
	FROM {{ref('sfdc_opportunity_xf')}}

)

with flatten as (

		SELECT 	opps.*,
				reason_for_loss,
				reasons.value :: STRING AS reason_for_loss_unpacked
		FROM opps,
		LATERAL flatten(input =>split(reason_for_loss, ';'), OUTER => TRUE) reasons

)

SELECT *
FROM flatten