with sfdc_opportunity as (

	SELECT distinct lead_source FROM {{ref('sfdc_opportunity')}}

),sfdc_lead as (

	SELECT distinct lead_source FROM {{ref('sfdc_lead')}}

), sfdc_contact as (

	SELECT distinct lead_source FROM {{ref('sfdc_contact')}}

), base as (

	SELECT * FROM sfdc_opportunity
	UNION ALL
	SELECT * FROM sfdc_lead
	UNION ALL 
	SELECT * FROM sfdc_contact

)--, lead_sources as (

	SELECT distinct lower(lead_source) AS lead_source
	FROM base
	WHERE lead_source IS NOT NULL

