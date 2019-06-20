{{ config({
    "schema": "analytics",
    "post-hook": "grant select on {{this}} to role reporter"
    })
}}

WITH base AS (
  
    SELECT *
    FROM {{ source('salesforce', 'opportunity_history') }}


), final AS (

    SELECT  *,
          datediff(day, createddate, 
            lead(createddate) OVER (PARTITION BY OPPORTUNITYID ORDER BY CREATEDDATE)) AS days_in_stage
    FROM base

)

SELECT amount,
closedate,
createdbyid,
createddate,
expectedrevenue,
forecastcategory,
id,
isdeleted,
opportunityid,
probability,
stagename,
systemmodstamp,
_sdc_batched_at,
_sdc_extracted_at,
_sdc_received_at,
_sdc_sequence,
_sdc_table_version,
days_in_stage 
FROM final
