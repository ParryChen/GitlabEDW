WITH source AS (

    SELECT *
    FROM {{ source('snapshots', 'sfdc_bizible_person_snapshots') }}

), deduped AS (

    SELECT 
      base.id                              AS person_id,
      CASE
        WHEN base.bizible2__lead__c IS NULL THEN contact.bizible2__lead__c
        ELSE base.bizible2__lead__c
      END                                  AS bizible_lead_id,
      base.bizible2__lead__c::VARCHAR      AS base_lead_id,
      contact.bizible2__lead__c::VARCHAR   AS contact_lead_id,
      base.bizible2__contact__c::VARCHAR   AS bizible_contact_id,
      base.initial_mql_date__c::TIMESTAMP  AS initial_mql_datetime,
      base.initial_mql_date__c::DATE       AS initial_mql_date,
      base.is_mql__c::BOOLEAN              AS is_mql,
      base.ownerid::VARCHAR                AS owner_id,
      base.person_status__c::VARCHAR       AS person_status,
      base.mql_date__c::TIMESTAMP          AS mql_datetime,
      base.mql_date__c::DATE               AS mql_date,
      base.lastmodifieddate::TIMESTAMP     AS last_modified_datetime,
      base.lastmodifieddate::DATE          AS last_modified_date,
      base.isdeleted::BOOLEAN              AS is_deleted
      
    FROM source AS base
    LEFT JOIN source AS contact
        ON base.bizible2__contact__c = contact.bizible2__contact__c
    WHERE is_deleted = 'FALSE' 
    QUALIFY (ROW_NUMBER() OVER(PARTITION BY bizible_contact_id ORDER BY base.lastmodifieddate DESC, base.createddate DESC) = 1
        OR ROW_NUMBER() OVER(PARTITION BY bizible_lead_id ORDER BY base.lastmodifieddate DESC, base.createddate DESC) = 1 )

), final AS (

    SELECT
      -- ids
      person_id,
      bizible_lead_id,
      bizible_contact_id,
      owner_id,

      -- dates
      initial_mql_datetime,
      initial_mql_date,
      mql_datetime,
      mql_date,
      last_modified_datetime,
      last_modified_date,
      
      -- person data
      person_status,

      --flags
      is_mql,
      is_deleted,
      
      -- snapshot metadata
      dbt_scd_id,
      dbt_updated_at,
      dbt_valid_from,
      dbt_valid_to

      
    FROM deduped
)

SELECT *
FROM final
