SELECT id AS sfdc_account_id,
       name,
       industry,
       TYPE,
       Sales_Segmentation__c as sales_segmentation
FROM sfdc.account
WHERE isdeleted=FALSE