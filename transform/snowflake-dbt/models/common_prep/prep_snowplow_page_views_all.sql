{{config({
    "materialized":"view",
    "tags":"product"
  })
}}

-- depends_on: {{ ref('snowplow_page_views') }}

WITH unioned_view AS (

{{ schema_union_all(
    'snowplow_', 
    'snowplow_page_views', 
    database_name=env_var('SNOWFLAKE_PREP_DATABASE'), 
    excluded_col = [
      'geo_zipcode',
      'geo_latitude',
      'geo_longitude',
      'ip_address',
      'page_view_index',
      'page_view_in_session_index',
      'max_session_page_view_index',
      'last_page_view_in_session'
      ]
    ) 
}}

)

SELECT 
  *,
  ROW_NUMBER() OVER (PARTITION BY user_snowplow_domain_id ORDER BY min_tstamp)  AS page_view_index,
  ROW_NUMBER() OVER (PARTITION BY session_id ORDER BY min_tstamp)               AS page_view_in_session_index,
  COUNT(*) OVER (PARTITION BY session_id)                                       AS max_session_page_view_index,
  CASE
      WHEN max_session_page_view_index = page_view_in_session_index
          THEN 1
      ELSE 0
  END                                                                           AS last_page_view_in_session
FROM unioned_view
