WITH source AS (

	SELECT *
	FROM historical.sales_quota

), renamed AS (


	SELECT account_owner,
			segment,
			role,
			start_date,
			adjusted_start_date,
			fte_date_ramp,
			fte_rep_productivity,
			termination_date,
			inactive,
			is_active,
			is_fte_today_ramp,
			is_fte_today_productivity,
			fte_annual_quota,
			2017_quota_plan,
			"2017-01-01" as 2017_january,
			"2017-02-01" as 2017_february,
			"2017-03-01" as 2017_march,    
			"2017-04-01" as 2017_april,    
			"2017-05-01" as 2017_may,    
			"2017-06-01" as 2017_june,    
			"2017-07-01" as 2017_july,    
			"2017-08-01" as 2017_august,    
			"2017-09-01" as 2017_september,    
			"2017-10-01" as 2017_october,    
			"2017-11-01" as 2017_november,    
			"2017-12-01" as 2017_december,    
			2017_ytd,
			2017_actual_quotas,
			2018_fte_quota,    
			"2018-01-01" as 2018_january,
			"2018-02-01" as 2018_february,
			"2018-03-01" as 2018_march,    
			"2018-04-01" as 2018_april,    
			"2018-05-01" as 2018_may,    
			"2018-06-01" as 2018_june,    
			"2018-07-01" as 2018_july,    
			"2018-08-01" as 2018_august,    
			"2018-09-01" as 2018_september,    
			"2018-10-01" as 2018_october,    
			"2018-11-01" as 2018_november,    
			"2018-12-01" as 2018_december,    
			2018_quota_ytd,
			2018_actual_quota		
	FROM source

)

SELECT *
FROM renamed