{{
  config(
    
    tags=['predictive_models', 'scores', 'unified'],
    snowflake_warehouse=generate_warehouse_name('XL'),
    materialized='table',
    description='Unified view of all predictive model scores (PTC, PTE, PTPF, PTPL, PTPT, PTPFSM)'
  )
}}

with ptc_scores AS (
  select
    'Propensity to Churn/Contract'          AS model_name,
    crm_account_id                          AS entity_id,
    score_date,
    score,
    decile,
    importance,
    score_group,
    insights,
    renewal_date,
    downtier_likely                         AS uptier_likely,
    run_id,
    model_version,
    sub_model,
    uploaded_at
  from {{ ref('ptc_scores') }}
),

pte_scores as (
  select
    'Propensity to Expand'                  AS model_name,
    crm_account_id                          AS entity_id,
    score_date,
    score,
    decile,
    importance,
    score_group,
    insights,
    null                                    AS renewal_date,
    uptier_likely,
    run_id,
    model_version,
    sub_model,
    uploaded_at
  from {{ ref('pte_scores') }}
),

ptpf_scores as (
  select
    'Propensity to Purchase - Free'         AS model_name,
    namespace_id                            AS entity_id,
    score_date,
    score,
    decile,
    null                                    AS importance,
    score_group,
    insights,
    null                                    AS renewal_date,
    null                                    AS uptier_likely,
    run_id,
    model_version,
    sub_model,
    uploaded_at
  from {{ ref('ptpf_scores') }}
),

ptpl_scores as (
  select
    'Propensity to Purchase - Leads'        AS model_name,
    lead_id                                 AS entity_id,
    score_date,
    score,
    decile,
    null                                    AS importance,
    score_group,
    insights,
    null                                    AS renewal_date,
    null                                    AS uptier_likely,
    run_id,
    model_version,
    sub_model,
    uploaded_at
  from {{ ref('ptpl_scores') }}

),

ptpt_scores as (
  select
    'Propensity to Purchase - Trials'       AS model_name,
    namespace_id                            AS entity_id,
    score_date,
    score,
    decile,
    importance,
    score_group,
    insights,
    null                                    AS renewal_date,
    null                                    AS uptier_likely,
    run_id,
    model_version,
    sub_model,
    uploaded_at
  from {{ ref('ptpt_scores') }}

),

ptpfsm_scores as (
  select 'Propensity to Purchase - SM Free' AS model_name,
    DIM_CRM_ACCOUNT_ID                      AS entity_id, 
    FIRST_PING,
    CORE_SCORE,
    null                                    AS DECILE, 
    null                                    AS IMPORTANCE,
    SCORE_GROUP,INSIGHTS,
    null                                    AS RENEWAL_DATE, 
    null                                    AS uptier_likely, 
    null                                    AS RUN_ID, 
    null                                    AS MODEL_VERSION,
    null                                    AS SUB_MODEL,
    UPLOADED_AT 
from {{ ref('ptpf_sm_plus_pu_descriptions') }}
)

select * from ptc_scores
union all
select * from pte_scores
union all
select * from ptpf_scores
union all
select * from ptpl_scores
union all
select * from ptpt_scores
union all
select * from ptpfsm_scores
