WITH source AS (

	SELECT *
	FROM {{ var("database") }}.salesforce_stitch.bizible2__bizible_person__c

), renamed AS (

    SELECT
      id                              AS person_id,
      bizible2__lead__c               AS bizible_lead_id,
      bizible2__contact__c            AS bizible_contact_id
      
    FROM source
	WHERE isdeleted = FALSE

)

SELECT *
FROM renamed
