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
       _last_dbt_run::date AS snapshot_date,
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
       total_contract_value,
       'stitch' AS origin

FROM ss_opportunity

UNION ALL

SELECT id AS sfdc_opportunity_id,
       recordtypeid AS record_type_id,
       snapshot_date,
       accountid AS account_id,
       stagename AS stage_name,
       leadsource AS lead_source,
       TYPE as sales_type,
       closedate AS close_date,
       sql_source__c AS generated_source,
        COALESCE(
            initcap(
                COALESCE(sales_segmentation_employees_o__c, sales_segmentation_o__c)
                ), 'Unknown')       AS sales_segment,
       sales_qualified_date__c AS sales_qualified_date,
       sales_accepted_date__c AS sales_accepted_date,
       reason_for_lost__c AS reason_for_loss,
       reason_for_lost_details__c AS reason_for_loss_details,
       name AS opportunity_name,
       ownerid AS owner_id,
       Incremental_ACV__c AS incremental_acv,
       ACV__c AS acv,
       Renewal_ACV__c AS renewal_acv,
       Amount AS total_contract_value,
       'legacy' AS origin

FROM old_ss_opportunity
