{{ config(schema='analytics') }}

WITH source AS (

	SELECT *
	FROM {{ var("database") }}.sheetload.metrics

), renamed AS (


	SELECT uniquekey 										as primary_key,
			month::date 									as month_of,
			nullif(total_revenue::float, '')				as total_revenue,
			nullif(licensed_users::float, '')				as licensed_users,
			nullif(rev_per_user::float, '')					as revenue_per_user,
			nullif(com_paid_users::float, '')				as com_paid_users,
			nullif(active_core_hosts::float, '')			as active_core_hosts,
			nullif(com_availability::float, '')				as com_availability,
			nullif(com_response_time::float, '')			as com_response_time,
			nullif(com_monthly_active_users::float, '')		as com_monthly_active_users,
			nullif(com_projects::float, '')					as com_projects,
			nullif(ending_cash::float, '')					as ending_cash,
			nullif(ending_loc::float, '')					as ending_loc,
			nullif(cash_change::float, '')					as cash_change,
			nullif(avg_monthly_burn::float, '')				as avg_monthly_burn,
			nullif(days_outstanding::float, '')				as days_outstanding,
			nullif(cash_remaining::float, '')				as cash_remaining,
			nullif(rep_prod_annualized::float, '')			as rep_prod_annualized,
			nullif(cac::float, '')							as cac,
			nullif(ltv::float, '')							as ltv,
			nullif(ltv_to_cac::float, '')					as ltv_to_cac,
			nullif(cac_ratio::float, '')					as cac_ratio,
			nullif(magic_number::float, '')					as magic_number,
			nullif(sales_efficiency::float, '')				as sales_efficiency,
			nullif(gross_burn_rate::float, '')				as gross_burn_rate,
			nullif(cap_consumption::float, '')				as capital_consumption,
			nullif(sclau::float, '')						as sclau,
			nullif(csat::float, '')							as csat,
			nullif(on_prem_sla::float, '')					as on_prem_sla,
			nullif(sub_sla::float, '')						as sub_sla
, '')
	FROM source

)

SELECT *
FROM renamed
