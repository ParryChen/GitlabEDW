{{ config(
    tags=["mnpi","gainsight"]
) }}

WITH source AS (

    SELECT *
    FROM {{ ref('csat_survey_flattened') }}

)

, base_csat_data AS (
SELECT
	a.gsid AS gs_response_id
	,a.survey_id
	,a.participant_id
	,a.person_id AS gs_person_id
    ,CASE WHEN a.gsid = '1SS9OLOK60IZZMA8RIMIOOZFUVL6GHHK50JG' THEN '1P02RKMLNB117PXAFWL4TBBMBMME86VX3PQP'
          WHEN a.gsid = '1SS9OLOK60IZZMA8RIUDQ8MOOULCKDC3ZXR4' THEN '1P02RKMLNB117PXAFWEQQMMB0CT2XMTPTAQH'
          WHEN a.gsid = '1SS9OLOK60IZZMA8RIGHEI7M6IV82Y9YNYNV' THEN '1P02RKMLNB117PXAFW0CU2BX10RS5QKLA22G'
          WHEN a.gsid = '1SS9OLOK60IZZMA8RIGHKY7IVGGML3JBSHMK' THEN '1P02RKMLNB117PXAFWPOXYLSEIQKZWKMUZ4P'
          ELSE a.company_id END AS gs_company_id
    ,MD5(CONCAT(a.person_id, gs_company_id)) AS person_company_id
	,a.responded_date AS responded_datetime
    ,a.responded_date::DATE AS responded_day
    ,d.fiscal_quarter_name_fy AS responded_fq_fy_name
    ,d.first_day_of_fiscal_quarter AS responded_fq_date
    ,CONCAT(MONTHNAME(responded_fq_date), ' ', YEAR(responded_fq_date)) AS survey_send_name
    ,'How satisfied are you with GitLab?' AS question_1_overall_satisfaction
	,a.sq_000574_score AS overall_satisfaction_score
	,a.sq_000574_value AS overall_satisfaction_text_value
    ,'How satisfied are you with the business value provided by GitLab?' AS question_2_business_value_satisfaction
	,a.sq_000577_score AS business_value_satisfaction_score
	,a.sq_000577_value AS business_value_satisfaction_text_value
	,'How satisfied are you with your experience when working with the GitLab team?' AS question_3_gitlab_team_satisfaction
    ,a.sq_000576_score AS gitlab_team_satisfaction_score
    ,a.sq_000576_value AS gitlab_team_satisfaction_text_value
	,'How satisfied are you with your teams'' adoption of GitLab?' AS question_4_gitlab_adoption_satisfaction
	,a.sq_000575_score AS gitlab_adoption_satisfaction_score
	,a.sq_000575_value AS gitlab_adoption_satisfaction_text_value
	,a.sq_000578 AS what_could_we_be_doing_better
	,a.sq_000579_answers AS role_type
	,a.saa_0002363_sq_000579_value AS role_is_developer_or_engineer
	,a.saa_0002361_sq_000579_value AS role_is_product_manager
	,a.saa_0002364_sq_000579_value AS role_is_administrator
	,a.saa_0002401_sq_000579_value AS role_is_billing_or_procurement
	,a.saa_0002362_sq_000579_value AS role_is_security
	,a.saa_0002360_sq_000579_value AS role_is_team_lead_or_manager
    ,IFF(a.sq_000579_answers ILIKE '%Executive Sponsor%', 1, 0) AS role_is_executive_sponsor
	,a.created_by
	,a.created_at
	,a.modified_by
	,a.modified_at
	,a.is_deleted
	,a._fivetran_deleted
	,a._fivetran_synced
-- NULL TESTS
	,IFF(overall_satisfaction_score IS NULL, 0, 1) AS q1_null_test
	,IFF(business_value_satisfaction_score IS NULL, 0, 1) AS q2_null_test
	,IFF(gitlab_team_satisfaction_score IS NULL, 0, 1) AS q3_null_test
	,IFF(gitlab_adoption_satisfaction_score IS NULL, 0, 1) AS q4_null_test
	,IFF(what_could_we_be_doing_better IS NULL, 0, 1) AS q5_null_test
	,q1_null_test + q2_null_test + q3_null_test + q4_null_test + q5_null_test AS num_of_questions_answered
FROM source a
LEFT JOIN PROD.common.dim_date d
	ON a.responded_date::DATE = d.date_actual
WHERE a._fivetran_deleted = false
	AND a.gsid NOT IN ('1SS9OLOK60IZZMA8RI6RRHVAL85P349TOR1E', '1SS9OLOK60IZZMA8RIT0N4HZU0B0KH53R0BX')
	AND num_of_questions_answered > 0
QUALIFY ROW_NUMBER() OVER (PARTITION BY person_company_id, survey_send_name ORDER BY num_of_questions_answered DESC NULLS LAST, a.responded_date DESC NULLS LAST) = 1
)

, join_account_info AS (
SELECT
	a.*
	,b.sfdc_account_id
	,c.crm_account_name
	,c.carr_this_account AS current_carr_this_account
    ,CASE WHEN c.carr_this_account >= 1000000 THEN '$1M+'
          WHEN c.carr_this_account >= 500000 AND c.carr_this_account < 1000000 THEN '$500k - $1M'
          WHEN c.carr_this_account >= 100000 AND c.carr_this_account < 500000 THEN '$100k - $500k'
          WHEN c.carr_this_account >= 30000 AND c.carr_this_account < 100000 THEN '$30k - $100k'
          WHEN c.carr_this_account < 30000 THEN 'Under $30k' END AS arr_bands_current_this_account
	,c.carr_account_family AS current_carr_account_family
    ,CASE WHEN c.carr_account_family >= 1000000 THEN '$1M+'
          WHEN c.carr_account_family >= 500000 AND c.carr_account_family < 1000000 THEN '$500k - $1M'
          WHEN c.carr_account_family >= 100000 AND c.carr_account_family < 500000 THEN '$100k - $500k'
          WHEN c.carr_account_family >= 30000 AND c.carr_account_family < 100000 THEN '$30k - $100k'
          WHEN c.carr_account_family < 30000 THEN 'Under $30k' END AS arr_bands_current_account_family
	,c.crm_account_type AS current_crm_account_type
    ,c.parent_crm_account_geo AS current_geo
    ,c.parent_crm_account_geo_pubsec_segment AS current_geo_pubsec_segment
    ,c.parent_crm_account_sales_segment AS current_sales_segment
    ,c.parent_crm_account_region AS current_region
    ,c.technical_account_manager AS current_csm
    ,c.tam_manager AS current_csm_manager
    ,CASE WHEN c.technical_account_manager IS NULL THEN 'Digital'
          WHEN c.technical_account_manager = 'TAM Scale' THEN 'On-Demand'
          ELSE 'CSM/A' END AS current_cs_coverage
	,e.crm_account_type AS snapshot_crm_account_type
	,e.carr_this_account AS snapshot_carr_this_account
    ,CASE WHEN e.carr_this_account >= 1000000 THEN '$1M+'
          WHEN e.carr_this_account >= 500000 AND e.carr_this_account < 1000000 THEN '$500k - $1M'
          WHEN e.carr_this_account >= 100000 AND e.carr_this_account < 500000 THEN '$100k - $500k'
          WHEN e.carr_this_account >= 30000 AND e.carr_this_account < 100000 THEN '$30k - $100k'
          WHEN e.carr_this_account < 30000 THEN 'Under $30k' END AS arr_bands_snapshot_this_account
	,e.carr_account_family AS snapshot_carr_account_family
    ,CASE WHEN e.carr_account_family >= 1000000 THEN '$1M+'
          WHEN e.carr_account_family >= 500000 AND e.carr_account_family < 1000000 THEN '$500k - $1M'
          WHEN e.carr_account_family >= 100000 AND e.carr_account_family < 500000 THEN '$100k - $500k'
          WHEN e.carr_account_family >= 30000 AND e.carr_account_family < 100000 THEN '$30k - $100k'
          WHEN e.carr_account_family < 30000 THEN 'Under $30k' END AS arr_bands_snapshot_account_family
	,e.parent_crm_account_geo AS snapshot_geo
	,e.parent_crm_account_geo_pubsec_segment AS snapshot_geo_pubsec_segment
	,e.parent_crm_account_sales_segment AS snapshot_sales_segment
	,e.parent_crm_account_region AS snapshot_region
	,e.technical_account_manager AS snapshot_csm
    ,e.tam_manager AS snapshot_csm_manager
	,CASE WHEN e.technical_account_manager IS NULL THEN 'Digital'
		  WHEN e.technical_account_manager = 'TAM Scale' THEN 'On-Demand'
 		  ELSE 'CSM/A' END AS snapshot_cs_coverage
FROM base_csat_data a
LEFT JOIN PROD.restricted_safe_workspace_sales.wk_gs_company b
	ON a.gs_company_id = b.gsid
LEFT JOIN PROD.restricted_safe_common.dim_crm_account c
	ON b.sfdc_account_id = c.dim_crm_account_id
LEFT JOIN PROD.restricted_safe_common.dim_crm_account_daily_snapshot e
	ON b.sfdc_account_id = e.dim_crm_account_id
		AND a.responded_day = e.snapshot_date
)

SELECT
    *
FROM join_account_info
