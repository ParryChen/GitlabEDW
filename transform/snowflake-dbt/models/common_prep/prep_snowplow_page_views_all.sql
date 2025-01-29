{{config({
    "materialized":"view",
    "tags":"product",
    "snowflake_warehouse": generate_warehouse_name('XL')
  })
}}

-- depends_on: {{ ref('snowplow_page_views') }}

WITH unioned_view AS (

{{ schema_union_all('snowplow_', 'snowplow_page_views', database_name=env_var('SNOWFLAKE_PREP_DATABASE')) }}

)

SELECT 
  * EXCLUDE (page_view_index, page_view_in_session_index, max_session_page_view_index, last_page_view_in_session), 
  -- we need to ask a DE to remove these columns from the previous monthly partions, however we need to validate the solution before doing that
  
  row_number() over (partition by user_snowplow_domain_id order by min_tstamp) as page_view_index,
  row_number() over (partition by session_id order by min_tstamp) as page_view_in_session_index,
  count(*) over (partition by session_id) as max_session_page_view_index,
  case
      when max_session_page_view_index = page_view_in_session_index
          then 1
      else 0
  end as last_page_view_in_session
FROM unioned_view
