WITH prep_user AS (

    SELECT
        email,
        leads_id,
        user_id,
        trial_start_date,
        created_at
    FROM {{ ref('customers_db_leads_source') }}
    WHERE trial_start_date IS NOT NULL
    QUALIFY ROW_NUMBER () OVER (PARTITION BY user_id ORDER BY created_at DESC) = 1

), trial_base AS (

    SELECT DISTINCT
        prep_user.email AS email_address,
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
       
), bizible_touchpoint_base AS (

    SELECT
        sfdc_contact_source.contact_email AS person_email,
        touchpoint_id AS dim_crm_touchpoint_id,
        sfdc_bizible_touchpoint_source.bizible_touchpoint_date,
        sfdc_bizible_touchpoint_source.bizible_landing_page
    FROM {{ ref('sfdc_contact_source') }}
    LEFT JOIN {{ ref('sfdc_bizible_person_source') }}
      ON sfdc_contact_source.contact_id = sfdc_bizible_person_source.bizible_contact_id
    LEFT JOIN {{ ref('sfdc_bizible_touchpoint_source') }}
      ON sfdc_bizible_person_source.person_id  = sfdc_bizible_touchpoint_source.bizible_person_id     
    UNION ALL
    SELECT
        sfdc_lead_source.lead_email AS person_email,
        touchpoint_id AS dim_crm_touchpoint_id,
        sfdc_bizible_touchpoint_source.bizible_touchpoint_date,
        sfdc_bizible_touchpoint_source.bizible_landing_page
    FROM {{ ref('sfdc_lead_source') }} 
    LEFT JOIN {{ ref('sfdc_bizible_person_source') }}
      ON sfdc_lead_source.lead_id = sfdc_bizible_person_source.bizible_lead_id
    LEFT JOIN {{ ref('sfdc_bizible_touchpoint_source') }}
      ON sfdc_bizible_person_source.person_id  = sfdc_bizible_touchpoint_source.bizible_person_id  

), final AS (

  SELECT
      trial_base.email_address,
      trial_base.user_id,
      trial_base.trial_type_grouped,
      trial_base.trial_start_date,
      trial_base.trial_url
  FROM bizible_touchpoint_base
  FULL JOIN trial_base
      ON bizible_touchpoint_base.person_email=trial_base.email_address
          AND bizible_touchpoint_base.bizible_touchpoint_date=trial_base.trial_start_date
          AND bizible_touchpoint_base.bizible_landing_page=trial_base.trial_url
  WHERE dim_crm_touchpoint_id IS NULL
      AND trial_base.email_address IS NOT NULL

)

SELECT
  {{ hash_sensitive_columns('final') }}
FROM final