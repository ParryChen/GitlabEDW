WITH source as (

	SELECT * FROM raw.greenhouse.offers

), renamed as (
		
	SELECT id as offer_id,
	    
	    --keys
	    application_id, 

	    --info
	    status as offer_status, 

	    created_at::timestamp as created_at, 
	    sent_at, 
	    resolved_at, 
	    start_date, 
	    created_by, 
	    updated_at

	FROM source

)

SELECT * 
FROM renamed