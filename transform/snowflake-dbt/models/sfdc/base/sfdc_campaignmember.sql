WITH source AS (

	SELECT *
	FROM {{ var("database") }}.salesforce_stitch.campaignmember

), renamed AS(

	SELECT
                 id as campaign_member_id,
         campaignid as campaign_member_campaign_id
          contactid as campaign_member_contact_id
             leadid as campaign_member_lead_id
    leadorcontactid as campaign_member_lead_or_contact_id
               type as campaign_member_type

		--keys
		--info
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
