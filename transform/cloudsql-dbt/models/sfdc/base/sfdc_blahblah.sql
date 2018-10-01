WITH source AS (

	SELECT *
	FROM sfdc.blahblah

), renamed AS(

  SELECT
    account_id,
    blahblah__c AS blah_blah
  FROM source

)

SELECT *
FROM renamed