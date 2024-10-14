WITH final AS (

    SELECT 
      --primary key
      prep_crm_account_daily_snapshot.crm_account_snapshot_id,
      prep_crm_account_daily_snapshot.dim_crm_account_id,

      --surrogate keys
      prep_crm_account_daily_snapshot.dim_parent_crm_account_id,
      prep_crm_account_daily_snapshot.dim_crm_user_id,
      prep_crm_account_daily_snapshot.merged_to_account_id,
      prep_crm_account_daily_snapshot.record_type_id,
      prep_crm_account_daily_snapshot.crm_account_owner_id,
      prep_crm_account_daily_snapshot.proposed_crm_account_owner_id,
      prep_crm_account_daily_snapshot.technical_account_manager_id,
      prep_crm_account_daily_snapshot.master_record_id,
      prep_crm_account_daily_snapshot.dim_crm_person_primary_contact_id,

      --dates
      prep_crm_account_daily_snapshot.crm_account_created_date_id,
      prep_crm_account_daily_snapshot.abm_tier_1_date_id,
      prep_crm_account_daily_snapshot.abm_tier_2_date_id,
      prep_crm_account_daily_snapshot.abm_tier_3_date_id,
      prep_crm_account_daily_snapshot.gtm_acceleration_date_id,
      prep_crm_account_daily_snapshot.gtm_account_based_date_id,
      prep_crm_account_daily_snapshot.gtm_account_centric_date_id,
      prep_crm_account_daily_snapshot.partners_signed_contract_date_id,
      prep_crm_account_daily_snapshot.technical_account_manager_date_id,
      prep_crm_account_daily_snapshot.next_renewal_date_id,
      prep_crm_account_daily_snapshot.customer_since_date_id,
      prep_crm_account_daily_snapshot.gs_first_value_date_id,
      prep_crm_account_daily_snapshot.gs_last_csm_activity_date_id,

      --measures
      prep_crm_account_daily_snapshot.count_active_subscription_charges,
      prep_crm_account_daily_snapshot.count_active_subscriptions,
      prep_crm_account_daily_snapshot.count_billing_accounts,
      prep_crm_account_daily_snapshot.count_licensed_users,
      prep_crm_account_daily_snapshot.count_of_new_business_won_opportunities,
      prep_crm_account_daily_snapshot.count_open_renewal_opportunities,
      prep_crm_account_daily_snapshot.count_opportunities,
      prep_crm_account_daily_snapshot.count_products_purchased,
      prep_crm_account_daily_snapshot.count_won_opportunities,
      prep_crm_account_daily_snapshot.count_concurrent_ee_subscriptions,
      prep_crm_account_daily_snapshot.count_ce_instances,
      prep_crm_account_daily_snapshot.count_active_ce_users,
      prep_crm_account_daily_snapshot.count_open_opportunities,
      prep_crm_account_daily_snapshot.count_using_ce,
      prep_crm_account_daily_snapshot.parent_crm_account_lam,
      prep_crm_account_daily_snapshot.parent_crm_account_lam_dev_count,
      prep_crm_account_daily_snapshot.carr_this_account,
      prep_crm_account_daily_snapshot.carr_account_family,
      prep_crm_account_daily_snapshot.potential_users,
      prep_crm_account_daily_snapshot.number_of_licenses_this_account,
      prep_crm_account_daily_snapshot.crm_account_zoom_info_number_of_developers,
      prep_crm_account_daily_snapshot.crm_account_zoom_info_total_funding,
      prep_crm_account_daily_snapshot.decision_maker_count_linkedin,
      prep_crm_account_daily_snapshot.number_of_employees,

      -- snapshot dates
      prep_crm_account_daily_snapshot.snapshot_id,
      prep_crm_account_daily_snapshot.snapshot_date,
      snapshot_dates.first_day_of_month                          AS snapshot_month,
      snapshot_dates.fiscal_year                                 AS snapshot_fiscal_year,
      snapshot_dates.fiscal_quarter_name_fy                      AS snapshot_fiscal_quarter_name,
      snapshot_dates.first_day_of_fiscal_quarter                 AS snapshot_fiscal_quarter_date,
      snapshot_dates.day_of_fiscal_quarter_normalised            AS snapshot_day_of_fiscal_quarter_normalised,
      snapshot_dates.day_of_fiscal_year_normalised               AS snapshot_day_of_fiscal_year_normalised,
      snapshot_dates.last_day_of_fiscal_quarter                  AS snapshot_last_day_of_fiscal_quarter,

      --metadata
      prep_crm_account_daily_snapshot.created_by_id,
      prep_crm_account_daily_snapshot.last_modified_by_id,
      prep_crm_account_daily_snapshot.last_modified_date_id,
      prep_crm_account_daily_snapshot.last_activity_date_id,
      prep_crm_account_daily_snapshot.is_deleted
    FROM {{ ref('prep_crm_account_daily_snapshot') }}
    LEFT JOIN {{ ref('prep_date') }} snapshot_dates
        ON prep_crm_account_daily_snapshot.snapshot_id=snapshot_dates.date_id

)

SELECT *
FROM final