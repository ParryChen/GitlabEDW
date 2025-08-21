{{ config({
    "materialized":"incremental",
    "incremental_strategy":"delete+insert",
    "unique_key":"session_id",
    "on_schema_change":"sync_all_columns",
    "post_hook":["{{ rolling_window_delete('session_start_at','month',25) }}"],
    "snowflake_warehouse": generate_warehouse_name('XL')
  })
}}

WITH all_web_page_views AS (

  SELECT * FROM {{ ref('prep_snowplow_page_views') }}

),

relevant_sessions AS (

  SELECT DISTINCT session_id
  FROM all_web_page_views

  {% if is_incremental() %}
    WHERE page_view_start_at > (
            SELECT
            COALESCE(
              MAX(session_start),
              '0001-01-01'    -- a long, long time ago
                ) as start_ts
            FROM {{ this }} )
    {% endif %}

),

-- only select sessions that had page views in this time frame
-- this strategy helps us grab _all_ of the page views for these
-- sessions, including the ones that occurred before the
-- MAX(session_start) in the table
web_page_views AS (

  SELECT 
    all_web_page_views.*
  FROM all_web_page_views
  INNER JOIN relevant_sessions 
    ON all_web_page_views.session_id = relevant_sessions.session_id

),

prep AS (

SELECT
  session_id,

  -- time
  MIN(page_view_start_at)                                                              AS session_start_at,
  MAX(page_view_end_at)                                                                AS session_end_at,


  -- engagement
  COUNT(*)                                                                             AS page_views,
  SUM(CASE WHEN was_user_engaged THEN 1 ELSE 0 END)                                    AS engaged_page_views,
  SUM(seconds_engaged)                                                                 AS session_seconds_engaged,
  MAX(CASE WHEN last_page_view_in_session = 1 THEN page_url END)                       AS exit_page_url


FROM web_page_views
GROUP BY 1

),

sessions AS (

SELECT
  -- user
  web_page_views.user_snowplow_domain_id,
  web_page_views.network_user_id,

  -- session
  web_page_views.session_id,
  web_page_views.session_index,

  -- session: time
  prep.session_start_at,
  prep.session_end_at,

  -- engagement
  prep.page_views,
  prep.engaged_page_views,
  prep.session_seconds_engaged,
  CASE
    WHEN prep.session_seconds_engaged BETWEEN 0 AND 9 THEN '0s to 9s'
    WHEN prep.session_seconds_engaged BETWEEN 10 AND 29 THEN '10s to 29s'
    WHEN prep.session_seconds_engaged BETWEEN 30 AND 59 THEN '30s to 59s'
    WHEN prep.session_seconds_engaged BETWEEN 60 AND 119 THEN '60s to 119s'
    WHEN prep.session_seconds_engaged BETWEEN 120 AND 239 THEN '120s to 239s'
    WHEN prep.session_seconds_engaged > 239 THEN '240s or more'
  END                                                                                          AS session_seconds_engaged_tier,

  COALESCE((prep.page_views = 1), FALSE)                                                          AS user_bounced,
  COALESCE((prep.page_views > 2 AND prep.session_seconds_engaged > 59) OR prep.engaged_page_views > 0, FALSE) AS user_engaged,

  -- first page
  web_page_views.page_url                                                                                   AS first_page_url,
  web_page_views.page_url_scheme                                                                            AS first_page_url_scheme,
  web_page_views.page_url_host                                                                              AS first_page_url_host,
  web_page_views.page_url_port                                                                              AS first_page_url_port,
  web_page_views.page_url_path                                                                              AS first_page_url_path,
  web_page_views.page_url_query                                                                             AS first_page_url_query,
  web_page_views.page_url_fragment                                                                          AS first_page_url_fragment,
  web_page_views.page_title                                                                                 AS first_page_title,

  -- last page
  prep.exit_page_url,

  -- referrer
  web_page_views.referrer_url,

  web_page_views.referrer_url_scheme,
  web_page_views.referrer_url_host,
  web_page_views.referrer_url_port,
  web_page_views.referrer_url_path,
  web_page_views.referrer_url_query,
  web_page_views.referrer_url_fragment,

  -- location
  web_page_views.user_country,
  web_page_views.user_region,
  web_page_views.user_region_name,
  web_page_views.user_city,
  web_page_views.user_timezone_name, -- can be NULL

  -- application
  web_page_views.app_id,

  -- browser
  web_page_views.browser_name,
  web_page_views.browser_major_version,
  web_page_views.browser_minor_version,
  web_page_views.browser_engine,
  web_page_views.browser_language,

  -- os
  web_page_views.os,
  web_page_views.os_name,
  web_page_views.os_manufacturer,
  web_page_views.os_timezone,

  -- device
  web_page_views.device_type,
  web_page_views.device_is_mobile,

  -- meta 
  web_page_views.glm_source,
  web_page_views.gitlab_standard_environment,
  web_page_views.gitlab_standard_extra,
  web_page_views.gitlab_standard_namespace_id,
  web_page_views.gitlab_standard_plan,
  web_page_views.gitlab_standard_google_analytics_id,
  web_page_views.gitlab_standard_project_id,
  web_page_views.gitlab_standard_user_id,
  web_page_views.gitlab_standard_source,
  web_page_views.gitlab_standard_is_gitlab_team_member

FROM web_page_views
INNER JOIN prep 
  ON web_page_views.session_id = prep.session_id
WHERE web_page_views.page_view_in_session_index = 1

)

SELECT * FROM sessions
