with ss_opportunity as (

       SELECT *
       FROM dbt_archive.sfdc_opportunity_archived
       WHERE is_deleted=FALSE

), old_ss_opportunity as (

       SELECT *
       FROM raw.gcloud_postgres_stitch.sfdc_derived_ss_opportunity
       WHERE isdeleted=FALSE

)

SELECT opportunity_id AS sfdc_opportunity_id,
       record_type_id,
       current_date() AS snapshot_date,
       account_id,
       stage_name,
       lead_source,
       sales_type,
       close_date,
       generated_source,
       sales_segment,
       sales_qualified_date,
       sales_accepted_date,
       reason_for_loss,
       reason_for_loss_details,
       opportunity_name,
       owner_id,
       incremental_acv,
       acv,
       renewal_acv,
       total_contract_value

FROM ss_opportunity

UNION ALL

SELECT id AS sfdc_opportunity_id,
       recordtypeid AS record_type_id,
       snapshot_date,
       accountid,
       stagename,
       leadsource,
       TYPE as sales_type,
       closedate,
       sql_source__c,
        COALESCE(
            initcap(
                COALESCE(sales_segmentation_employees_o__c, sales_segmentation_o__c)
                ), 'Unknown')       AS sales_segment,
       sales_qualified_date__c,
       sales_accepted_date__c,
       reason_for_lost__c as reason_for_loss,
       reason_for_lost_details__c as reason_for_loss_details,
       name,
       ownerid,
       Incremental_ACV__c AS iacv,
       ACV__c as ACV,
       Renewal_ACV__c as Renewal_ACV,
       Amount as TCV

FROM old_ss_opportunity
