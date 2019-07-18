WITH source as (

	SELECT * FROM raw.greenhouse.sources

), renamed as (

	SELECT id AS source_id,
		
		--keys	
	    organization_id,
	    name as source_name,
	    type as source_type,

	    created_at::timestamp as created_at,
	    updated_at::timestamp as updated_at
	
	FROM source
)

SELECT * 
FROM renamed