{{ config(
    materialized='table'
) }}

WITH leads AS (

    SELECT
        sfdc_lead_snapshots_source.dbt_valid_from,
        COALESCE(sfdc_lead_source.converted_contact_id, sfdc_lead_snapshots_source.lead_id) AS sfdc_record_id, -- If it became a contact at any point in time, use that as the identifier
        sfdc_lead_snapshots_source.lead_status AS status, 
        sfdc_lead_snapshots_source.marketo_qualified_lead_datetime,
        sfdc_lead_snapshots_source.accepted_datetime, 
        sfdc_lead_snapshots_source.qualifying_datetime, 
        sfdc_lead_snapshots_source.qualified_datetime
        
    FROM {{ ref('sfdc_lead_snapshots_source') }} AS sfdc_lead_snapshots_source
    LEFT JOIN {{ ref('sfdc_lead_source') }} AS sfdc_lead_source -- so we can retrieve the latest converted_contact_id
        ON sfdc_lead_snapshots_source.lead_id = sfdc_lead_source.lead_id

), contacts_and_leads AS (

    SELECT *
    FROM leads

    UNION ALL
    
    SELECT
        dbt_valid_from,
        contact_id,
        contact_status,
        marketo_qualified_lead_datetime,
        accepted_datetime,
        qualifying_datetime,
        qualified_datetime
    FROM {{ ref('sfdc_contact_snapshots_source') }}
    ORDER BY dbt_valid_from ASC 
    
)
    
SELECT
    dbt_valid_from,
    sfdc_record_id,
    status,
    marketo_qualified_lead_datetime,
    accepted_datetime,
    qualifying_datetime,
    qualified_datetime
FROM contacts_and_leads
QUALIFY ROW_NUMBER() OVER(PARTITION BY sfdc_record_id, marketo_qualified_lead_datetime ORDER BY dbt_valid_from DESC) = 1 -- Latest record per person || mql_date combination
