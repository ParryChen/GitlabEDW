WITH source AS (

	SELECT *
	FROM {{ var("database") }}.salesforce_stitch.campaignmember

), renamed AS(

	SELECT
		      id as activity_id,
		 subject as activity_subject
	activitydate as activity_date
		   owner as activity_owner 
		   email as activity_email
		    what as activity_related_to

		--keys
		--info
		--data_quality_description__c as data_quality_description,
		--data_quality_score__c as data_quality_score,
		--projections
		--results
		--metadata

	FROM source
	WHERE isdeleted = FALSE

)

SELECT *
FROM renamed


--- excluded columns
