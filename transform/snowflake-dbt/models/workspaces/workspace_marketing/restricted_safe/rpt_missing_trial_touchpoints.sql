
WITH missing_mql_touchpoint AS (

    SELECT
        sfdc_record_id,
        email_hash,
        marketo_lead_id,
        mql_date_first_pt
    FROM common_mart_marketing.mart_crm_person
    WHERE bizible_mql_touchpoint_id IS NULL
        AND mql_date_first_pt IS NOT NULL

), prep_user_hashed AS (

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
       
), joined AS (

  SELECT
    missing_mql_touchpoint.email_hash,
    missing_mql_touchpoint.marketo_lead_id,
    trial_base.user_id,
    trial_base.trial_type_grouped,
    trial_base.trial_start_date,
    trial_base.trial_url,
    ROW_NUMBER () OVER (PARTITION BY missing_mql_touchpoint.sfdc_record_id ORDER BY trial_base.trial_start_date DESC) AS trial_order_by_person
  FROM missing_mql_touchpoint
  LEFT JOIN trial_base
      ON bizible_touchpoint_base.email_hash=trial_base.email_hash
  WHERE trial_base.email_hash IS NOT NULL
    AND trial_base.trial_start_date <= missing_mql_touchpoint.mql_date_first_pt

), final AS (

  SELECT
      email_hash,
      marketo_lead_id,
      user_id,
      trial_type_grouped,
      trial_base.trial_start_date,
      trial_base.trial_url
  FROM joined
  WHERE trial_order_by_person = 1

)

SELECT *
FROM final