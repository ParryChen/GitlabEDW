WITH source AS (

	SELECT *
	FROM {{ var("database") }}.salesforce_stitch.campaignmember

), renamed AS(

	SELECT
      id              AS campaign_member_id,
     
	 	--keys
      campaignid      AS campaign_member_campaign_id
      contactid       AS campaign_member_contact_id
      leadid          AS campaign_member_lead_id

		--info
      type            AS campaign_member_type

		--data_quality_description__c as data_quality_description,
		--data_quality_score__c as data_quality_score,
		--projections
		--results
		--metadata
       createddate as campaign_member_created_date,
       createdbyid as campaign_member_created_by_id,
		systemmodstamp

	FROM source
	WHERE isdeleted = FALSE

)

SELECT *
FROM renamed


--- excluded columns
