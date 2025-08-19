{{
  config(
    
    tags=['predictive_models', 'scores', 'unified'],
    snowflake_warehouse=generate_warehouse_name('XL'),
    materialized='table',
    description='Unified view of all predictive model scores (PTC, PTE, PTPF, PTPL, PTPT)'
  )
}}

{{ simple_cte([
    ('ptc_scores' ,   'ptc_scores' ),
    ('pte_scores' ,   'pte_scores' ),
    ('ptpf_scores',   'ptpf_scores'),
    ('ptpl_scores',   'ptpl_scores'),
    ('ptpt_scores',   'ptpt_scores')
]) }},


ptc_scores as (
  select
    'PTC' as model_name,
    crm_account_id as entity_id,
    score_date,
    score,
    decile,
    importance,
    score_group,
    insights,
    renewal_date,
    downtier_likely as uptier_likely,
    run_id,
    model_version,
    sub_model,
    uploaded_at
  from ptc_scores
),

pte_scores as (
  select
    'PTE' as model_name,
    crm_account_id as entity_id,
    score_date,
    score,
    decile,
    importance,
    score_group,
    insights,
    null as renewal_date,
    uptier_likely,
    run_id,
    model_version,
    sub_model,
    uploaded_at
  from pte_scores
),

ptpf_scores as (
  select
    'PTPF' as model_name,
    namespace_id as entity_id,
    score_date,
    score,
    decile,
    null as importance,
    score_group,
    insights,
    null as renewal_date,
    null as uptier_likely,
    run_id,
    model_version,
    sub_model,
    uploaded_at
  from ptpf_scores
),

ptpl_scores as (
  select
    'PTPL' as model_name,
    lead_id as entity_id,
    score_date,
    score,
    decile,
    null as importance,
    score_group,
    insights,
    null as renewal_date,
    null as uptier_likely,
    run_id,
    model_version,
    sub_model,
    uploaded_at
  from ptpl_scores

),

ptpt_scores as (
  select
    'PTPT' as model_name,
    namespace_id as entity_id,
    score_date,
    score,
    decile,
    importance,
    score_group,
    insights,
    null as renewal_date,
    null as uptier_likely,
    run_id,
    model_version,
    sub_model,
    uploaded_at
  from ptpt_scores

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