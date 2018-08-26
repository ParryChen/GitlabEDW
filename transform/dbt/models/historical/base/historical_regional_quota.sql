WITH source AS (

	SELECT *
	FROM historical.regional_quotas

), renamed AS (


	SELECT "Bookings at Quota"::date as month_of,
			"EMEA" as emea,
			"Public Sector" as public_sector,
			"US East" as us_east,
			"US Central" as us_central,
			"US West" as us_west,
			"APAC" as apac,
			"Channel" as channel,
			"Self Serve/SMB" as self_serve	
	FROM source

)

SELECT *
FROM renamed