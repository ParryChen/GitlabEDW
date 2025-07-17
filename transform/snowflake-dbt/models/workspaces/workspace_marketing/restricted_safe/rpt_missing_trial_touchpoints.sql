WITH prep_user_hashed AS (

  SELECT
    {{ hash_sensitive_columns('customers_db_leads_source') }}
  FROM {{ ref('customers_db_leads_source') }}

), prep_user AS (

    SELECT
        email_hash,
        leads_id,
        user_id,
        trial_start_date,
        created_at
    FROM prep_user_hashed
    WHERE trial_start_date IS NOT NULL
    QUALIFY ROW_NUMBER () OVER (PARTITION BY user_id ORDER BY created_at DESC) = 1

), trial_base AS (

    SELECT DISTINCT
        prep_user.email_hash AS email_hash,
        prep_user.user_id,
        prep_trial.trial_start_date,
        CASE
            WHEN prep_trial.product_rate_plan_id = 'saas-gitlab-duo-enterprise-trial-plan-id'
                THEN 'Duo Enterprise'
            WHEN prep_trial.product_rate_plan_id = 'ultimate-saas-trial-w-duo-enterprise-trial-plan-id'
                THEN 'Ultimate with Duo Enterprise'
            WHEN prep_trial.product_rate_plan_id = 'ultimate-saas-trial-paid-customer-w-duo-enterprise-trial-plan-id'
                THEN 'Ultimate Customer with Duo Trial'
            WHEN prep_trial.product_rate_plan_id = 'saas-gitlab-duo-pro-trial-plan-id'
                THEN 'Duo Pro'
            ELSE 'Not Grouped'
        END AS trial_type_grouped,
        CASE
            WHEN trial_type_grouped = 'Duo Enterprise'
                THEN 'gitlab.com/-/trials/duo_enterprise/new'
            WHEN trial_type_grouped = 'Duo Pro'
                THEN 'gitlab.com/-/trials/duo_pro/new'
            WHEN trial_type_grouped = 'Ultimate with Duo Enterprise' --new customer
                -- AND prep_user.created_at::DATE = prep_trial.trial_start_date::DATE 
                THEN 'gitlab.com/-/trial_registrations/new'
            WHEN trial_type_grouped = 'Ultimate Customer with Duo Trial' -- existing customer
                -- AND prep_user.created_at::DATE < prep_trial.trial_start_date::DATE 
                THEN 'gitlab.com/-/trials/new'
        END AS trial_url
    FROM {{ ref('prep_trial') }}
    LEFT JOIN prep_user
        ON prep_trial.user_id=prep_user.user_id
    WHERE prep_trial.trial_start_date >= '2024-02-01'
        AND trial_type_grouped != 'Not Grouped'
       
), sfdc_countact_source_hashed AS (

  SELECT
    {{ hash_sensitive_columns('sfdc_contact_source') }}
  FROM {{ ref('sfdc_contact_source') }}

), sfdc_lead_source_hashed AS (

  SELECT
    {{ hash_sensitive_columns('sfdc_lead_source') }}
  FROM {{ ref('sfdc_lead_source') }}

), bizible_touchpoint_base AS (

    SELECT
        sfdc_countact_source_hashed.contact_email_hash AS email_hash,
        sfdc_countact_source_hashed.contact_id AS sfdc_record_id,
        touchpoint_id AS dim_crm_touchpoint_id,
        sfdc_bizible_touchpoint_source.bizible_touchpoint_date,
        sfdc_bizible_touchpoint_source.bizible_landing_page
    FROM sfdc_countact_source_hashed
    LEFT JOIN {{ ref('sfdc_bizible_person_source') }}
      ON sfdc_countact_source_hashed.contact_id = sfdc_bizible_person_source.bizible_contact_id
    LEFT JOIN {{ ref('sfdc_bizible_touchpoint_source') }}
      ON sfdc_bizible_person_source.person_id  = sfdc_bizible_touchpoint_source.bizible_person_id     
    UNION ALL
    SELECT
        sfdc_lead_source_hashed.lead_email_hash AS email_hash,
        sfdc_lead_source_hashed.lead_id AS sfdc_record_id,
        touchpoint_id AS dim_crm_touchpoint_id,
        sfdc_bizible_touchpoint_source.bizible_touchpoint_date,
        sfdc_bizible_touchpoint_source.bizible_landing_page
    FROM sfdc_lead_source_hashed
    LEFT JOIN {{ ref('sfdc_bizible_person_source') }}
      ON sfdc_lead_source_hashed.lead_id = sfdc_bizible_person_source.bizible_lead_id
    LEFT JOIN {{ ref('sfdc_bizible_touchpoint_source') }}
      ON sfdc_bizible_person_source.person_id  = sfdc_bizible_touchpoint_source.bizible_person_id  

), final AS (

  SELECT
      trial_base.email_hash,
      trial_base.user_id,
      trial_base.trial_type_grouped,
      trial_base.trial_start_date,
      trial_base.trial_url
  FROM bizible_touchpoint_base
  FULL JOIN trial_base
      ON bizible_touchpoint_base.email_hash=trial_base.email_hash
          AND bizible_touchpoint_base.bizible_touchpoint_date=trial_base.trial_start_date
          AND bizible_touchpoint_base.bizible_landing_page=trial_base.trial_url
  WHERE dim_crm_touchpoint_id IS NULL
      AND trial_base.email_hash IS NOT NULL
      AND sfdc_record_id IS NOT NULL

)

SELECT *
FROM final