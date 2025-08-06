WITH source AS (

  SELECT *
  FROM {{ source('salesforce', 'case') }}

),

renamed AS (
select c.accountid,
        account_owner__c, --AE
        casenumber,
        c.createddate,
        c.ownerid,
        a.technical_account_manager,--lookup user Technical_Account_Manager_LU__c, full name: Technical_Account_Manager_Name__c
        a.parent_crm_account_geo as GEO,
        a.crm_account_owner as case_owner,--this should be the case owner (csm/a assigned to account or TAM Scale it is AE or RM)
        c.id AS case_id,
        full_name__c as created_by_user,
        email as create_by_email,
        status,
        subject,
        current_hosting_environment__c,
        account_demographics_region__c,
        account_demographics_upa_country__c,
        account_demographics_area__c,
        account_demographics_role_type__c,
        opportunity__c,
        days_since_last_activity__c,
        what_is_the_use_case__c as primary_use_case,
        competitor__c,
        predicted_risk_impact__c,
        at_risk_account_type__c,
        general_description_additional_context__c,
        who_needs_to_be_involved__c,
        severity__c,
        customer_meeting_notes__c,
        escalation_exit_criteria__c,
        product_dri__c,
        customer_collaboration_project__c,
        case_age__c,
        //notes__c --don't worry about this,
        isclosed,
        is_escalation__c,
        CASE
        WHEN what_is_the_use_case__c = 'Infrastructure' THEN 'Platforms & Infrastructure'
        WHEN what_is_the_use_case__c = 'Security (formerly DevSecOps)' THEN 'Security'
        WHEN what_is_the_use_case__c = 'Security' THEN 'Security'
        WHEN what_is_the_use_case__c = 'Compliance' THEN 'Security'
        WHEN what_is_the_use_case__c = 'SCM' THEN 'Core DevOps'
        WHEN what_is_the_use_case__c = 'Agile Planning' THEN 'Core DevOps'
        WHEN what_is_the_use_case__c = 'Artifact Management' THEN 'Core DevOps'
        WHEN what_is_the_use_case__c = 'CD' THEN 'Core DevOps'
        WHEN what_is_the_use_case__c = 'CI' THEN 'Core DevOps'
        WHEN what_is_the_use_case__c = 'AI' THEN 'AI'
        WHEN what_is_the_use_case__c = 'Monetization' THEN 'Monetization'
        WHEN what_is_the_use_case__c = 'Other' THEN 'Other'
        ELSE 'Other'  -- Default case for any unmapped values
        END AS product_area,
        //product_deployment_type,
        //product_rate_plan_category,
        arr Account_total_arr
from RAW.SALESFORCE_V2_STITCH.CASE c
left join PROD.restricted_safe_common.dim_crm_account a
    on c.accountid = a.dim_crm_account_id
left join RAW.SALESFORCE_V2_STITCH.USER u
    on c.createdbyid = u.id
--The below may not be necessary as we have it on the account already
LEFT JOIN
    (SELECT dim_crm_account_id,
    sum(arr) as arr
    FROM PROD.RESTRICTED_SAFE_COMMON_MART_SALES.mart_arr_all
    WHERE arr_month = DATE_TRUNC('MONTH', DATEADD('MONTH', -1, CURRENT_DATE()))
    group by 1) arr
    ON c.accountid = arr.dim_crm_account_id
where is_escalation__c = 'Yes'
and not isclosed)