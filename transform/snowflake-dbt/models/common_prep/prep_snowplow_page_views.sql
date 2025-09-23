{{ config({
    "materialized":"incremental",
    "incremental_strategy":"delete+insert",
    "unique_key":"page_view_id",
    "on_schema_change":"sync_all_columns",
    "snowflake_warehouse": generate_warehouse_name('XL')
  })
}}

WITH source AS (
  SELECT *
  FROM {{ ref('prep_snowplow_web_page') }}
  WHERE TRUE
  {% if is_incremental() %}
  AND behavior_at > DATEADD('day', -7, (SELECT MAX(page_view_end_at) FROM {{ this }}))
  {% endif %}
),

filtered_events AS (

  SELECT * FROM source
  {% if is_incremental() %}
    WHERE behavior_at > (SELECT MAX(page_view_end_at) FROM {{ this }})
  {% endif %}

),

-- we need to grab all events for any session that has appeared
-- in order to correctly process the session index below
relevant_sessions AS (

  SELECT DISTINCT session_id
  FROM filtered_events
),

web_events AS (

  SELECT source.*
  FROM source
  INNER JOIN relevant_sessions
    ON source.session_id = relevant_sessions.session_id

),

page_view_aggregation AS (

  SELECT

    web_page_id,
    ARRAY_AGG(IFF(
      event_name = 'page_view',
      OBJECT_CONSTRUCT(
        'user_snowplow_domain_id', user_snowplow_domain_id,
        'network_user_id', network_user_id,
        'session_id', session_id,
        'session_index', session_index,
        'page_url_host', page_url_host,
        'page_url_path', page_url_path,
        'page_url_scheme', page_url_scheme,
        'page_url_port', page_url_port,
        'page_url_query', page_url_query,
        'page_url_fragment', page_url_fragment,
        'page_title', page_title,
        'referrer_url_scheme', referrer_url_scheme,
        'referrer_url_host', referrer_url_host,
        'referrer_url_port', referrer_url_port,
        'referrer_url_path', referrer_url_path,
        'referrer_url_query', referrer_url_query,
        'referrer_url_fragment', referrer_url_fragment,
        'user_country', user_country,
        'user_region', user_region,
        'user_region_name', user_region_name,
        'user_city', user_city,
        'user_timezone_name', user_timezone_name,
        'app_id', app_id,
        'browser_name', browser_name,
        'browser_major_version', browser_major_version,
        'browser_minor_version', browser_minor_version,
        'browser_engine', browser_engine,
        'browser_language', browser_language,
        'os', os,
        'os_name', os_name,
        'os_manufacturer', os_manufacturer,
        'os_timezone', os_timezone,
        'device_type', device_type,
        'is_device_mobile', is_device_mobile,
        'glm_source', glm_source,
        'gitlab_standard_environment', gitlab_standard_environment,
        'gitlab_standard_extra', gitlab_standard_extra,
        'gitlab_standard_namespace_id', gitlab_standard_namespace_id,
        'gitlab_standard_plan', gitlab_standard_plan,
        'gitlab_standard_google_analytics_id', gitlab_standard_google_analytics_id,
        'gitlab_standard_project_id', gitlab_standard_project_id,
        'gitlab_standard_user_id', gitlab_standard_user_id,
        'gitlab_global_user_id', gitlab_global_user_id,
        'gitlab_standard_source', gitlab_standard_source,
        'gitlab_standard_is_gitlab_team_member', gitlab_standard_is_gitlab_team_member,
        'referrer_url', referrer_url,
        'page_url', page_url,
        'device_created_at', device_created_at
      ),
      NULL
    ))                                                                       AS page_view_data,
    MIN(behavior_at::TIMESTAMP)                                              AS min_behavior_at,
    MAX(behavior_at::TIMESTAMP)                                              AS max_behavior_at,
    SUM(IFF(event_name = 'page_view', 1, 0))                                 AS page_view_count,
    SUM(IFF(event_name = 'page_ping', 1, 0))                                 AS page_ping_count,
    page_ping_count * 30                                                     AS seconds_engaged,

    MAX(IFF(doc_width = 0 OR doc_height = 0, NULL, doc_width))               AS max_document_width,
    MAX(IFF(doc_width = 0 OR doc_height = 0, NULL, doc_height))              AS max_document_height,
    MAX(IFF(doc_width = 0 OR doc_height = 0, NULL, browser_view_width))      AS max_browser_view_width,
    MAX(IFF(doc_width = 0 OR doc_height = 0, NULL, browser_view_height))     AS max_browser_view_height,
    LEAST(GREATEST(MIN(COALESCE(pp_xoffset_min, 0)), 0), MAX(doc_width))     AS hmin,
    LEAST(GREATEST(MAX(COALESCE(pp_xoffset_max, 0)), 0), MAX(doc_width))     AS hmax,
    LEAST(GREATEST(MIN(COALESCE(pp_yoffset_min, 0)), 0), MAX(doc_height))    AS vmin,
    LEAST(GREATEST(MAX(COALESCE(pp_yoffset_max, 0)), 0), MAX(doc_height))    AS vmax,

    ROUND(100 * (GREATEST(hmin, 0) / NULLIF(max_document_width::FLOAT, 0)))  AS relative_hmin,
    ROUND(100 * (
      LEAST(hmax + max_browser_view_width, max_document_width)
      / NULLIF(max_document_width::FLOAT, 0)
    ))                                                                       AS relative_hmax,
    ROUND(100 * (GREATEST(vmin, 0) / NULLIF(max_document_height::FLOAT, 0))) AS relative_vmin,
    ROUND(100 * (
      LEAST(vmax + max_browser_view_height, max_document_height)
      / NULLIF(max_document_height::FLOAT, 0)
    ))                                                                       AS relative_vmax,

    -- Navigation timing metrics - collect raw values
    MIN(NULLIF(performance_timing_navigationstart, 0))                       AS _navigation_start,
    MIN(NULLIF(performance_timing_redirectstart, 0))                         AS _redirect_start,
    MIN(NULLIF(performance_timing_redirectend, 0))                           AS _redirect_end,
    MIN(NULLIF(performance_timing_fetchstart, 0))                            AS _fetch_start,
    MIN(NULLIF(performance_timing_domainlookupstart, 0))                     AS _domain_lookup_start,
    MIN(NULLIF(performance_timing_domainlookupend, 0))                       AS _domain_lookup_end,
    MIN(NULLIF(performance_timing_secureconnectionstart, 0))                 AS _secure_connection_start,
    MIN(NULLIF(performance_timing_connectstart, 0))                          AS _connect_start,
    MIN(NULLIF(performance_timing_connectend, 0))                            AS _connect_end,
    MIN(NULLIF(performance_timing_requeststart, 0))                          AS _request_start,
    MIN(NULLIF(performance_timing_responsestart, 0))                         AS _response_start,
    MIN(NULLIF(performance_timing_responseend, 0))                           AS _response_end,
    MIN(NULLIF(performance_timing_unloadeventstart, 0))                      AS _unload_event_start,
    MIN(NULLIF(performance_timing_unloadeventend, 0))                        AS _unload_event_end,
    MIN(NULLIF(performance_timing_domloading, 0))                            AS _dom_loading,
    MIN(NULLIF(performance_timing_dominteractive, 0))                        AS _dom_interactive,
    MIN(NULLIF(performance_timing_domcontentloadedeventstart, 0))            AS _dom_content_loaded_event_start,
    MIN(NULLIF(performance_timing_domcontentloadedeventend, 0))              AS _dom_content_loaded_event_end,
    MIN(NULLIF(performance_timing_domcomplete, 0))                           AS _dom_complete,
    MIN(NULLIF(performance_timing_loadeventstart, 0))                        AS _load_event_start,
    MIN(NULLIF(performance_timing_loadeventend, 0))                          AS _load_event_end,

    -- Calculate time differences between navigation events
    -- Only calculate when both values exist and end time >= start time
    IFF(
      _redirect_start IS NOT NULL AND _redirect_end IS NOT NULL AND _redirect_end >= _redirect_start,
      _redirect_end - _redirect_start, NULL
    )                                                                        AS redirect_time_in_ms,

    IFF(
      _unload_event_start IS NOT NULL AND _unload_event_end IS NOT NULL AND _unload_event_end >= _unload_event_start,
      _unload_event_end - _unload_event_start, NULL
    )                                                                        AS unload_time_in_ms,

    IFF(
      _fetch_start IS NOT NULL AND _domain_lookup_start IS NOT NULL AND _domain_lookup_start >= _fetch_start,
      _domain_lookup_start - _fetch_start, NULL
    )                                                                        AS app_cache_time_in_ms,

    IFF(
      _domain_lookup_start IS NOT NULL AND _domain_lookup_end IS NOT NULL AND _domain_lookup_end >= _domain_lookup_start,
      _domain_lookup_end - _domain_lookup_start, NULL
    )                                                                        AS dns_time_in_ms,

    IFF(
      _connect_start IS NOT NULL AND _connect_end IS NOT NULL AND _connect_end >= _connect_start,
      _connect_end - _connect_start, NULL
    )                                                                        AS tcp_time_in_ms,

    IFF(
      _request_start IS NOT NULL AND _response_start IS NOT NULL AND _response_start >= _request_start,
      _response_start - _request_start, NULL
    )                                                                        AS request_time_in_ms,

    IFF(
      _response_start IS NOT NULL AND _response_end IS NOT NULL AND _response_end >= _response_start,
      _response_end - _response_start, NULL
    )                                                                        AS response_time_in_ms,

    IFF(
      _dom_loading IS NOT NULL AND _dom_complete IS NOT NULL AND _dom_complete >= _dom_loading,
      _dom_complete - _dom_loading, NULL
    )                                                                        AS processing_time_in_ms,

    IFF(
      _dom_loading IS NOT NULL AND _dom_interactive IS NOT NULL AND _dom_interactive >= _dom_loading,
      _dom_interactive - _dom_loading, NULL
    )                                                                        AS dom_loading_to_interactive_time_in_ms,

    IFF(
      _dom_interactive IS NOT NULL AND _dom_complete IS NOT NULL AND _dom_complete >= _dom_interactive,
      _dom_complete - _dom_interactive, NULL
    )                                                                        AS dom_interactive_to_complete_time_in_ms,

    IFF(
      _load_event_start IS NOT NULL AND _load_event_end IS NOT NULL AND _load_event_end >= _load_event_start,
      _load_event_end - _load_event_start, NULL
    )                                                                        AS onload_time_in_ms,

    IFF(
      _navigation_start IS NOT NULL AND _load_event_end IS NOT NULL AND _load_event_end >= _navigation_start,
      _load_event_end - _navigation_start, NULL
    )                                                                        AS total_time_in_ms

  FROM web_events
  GROUP BY 1
  HAVING page_view_count > 0
    AND max_document_width > 0
    AND max_document_height > 0

),

session_index AS (

  SELECT
    *,
    ROW_NUMBER() OVER (PARTITION BY page_view_data[0]['user_snowplow_domain_id'] ORDER BY page_view_data[0]['device_created_at']) AS page_view_index,
    ROW_NUMBER() OVER (PARTITION BY page_view_data[0]['session_id'] ORDER BY page_view_data[0]['device_created_at'])              AS page_view_in_session_index,
    COUNT(*) OVER (PARTITION BY page_view_data[0]['session_id'])                                                                  AS max_session_page_view_index,

    IFF(max_session_page_view_index = page_view_in_session_index, TRUE, FALSE)                                                    AS is_last_page_view_in_session,

    -- No documentation for why this is being converted, recomend not converting in future revision
    --CONVERT_TIMEZONE('UTC', 'America/New_York', min_derived_at)                                                                   AS page_view_start_at,
    --CONVERT_TIMEZONE('UTC', 'America/New_York', max_derived_at)                                                                   AS page_view_end_at,

    min_behavior_at AS page_view_start_at,
    max_behavior_at  AS page_view_end_at,

    --COALESCE(page_view_data[0]['os_timezone'], 'America/New_York')                                                                AS page_view_start_local,
    --COALESCE(page_view_data[0]['os_timezone'], 'America/New_York')                                                                AS page_view_end_local,

    CASE
      WHEN seconds_engaged BETWEEN 0 AND 9 THEN '0s to 9s'
      WHEN seconds_engaged BETWEEN 10 AND 29 THEN '10s to 29s'
      WHEN seconds_engaged BETWEEN 30 AND 59 THEN '30s to 59s'
      WHEN seconds_engaged > 59 THEN '60s or more'
    END                                                                                                                           AS seconds_engaged_tier,

    hmax                                                                                                                          AS horizontal_pixels_scrolled,
    vmax                                                                                                                          AS vertical_pixels_scrolled,

    relative_hmax                                                                                                                 AS horizontal_percentage_scrolled,
    relative_vmax                                                                                                                 AS vertical_percentage_scrolled,

    CASE
      WHEN relative_vmax BETWEEN 0 AND 24 THEN '0% to 24%'
      WHEN relative_vmax BETWEEN 25 AND 49 THEN '25% to 49%'
      WHEN relative_vmax BETWEEN 50 AND 74 THEN '50% to 74%'
      WHEN relative_vmax BETWEEN 75 AND 100 THEN '75% to 100%'
    END                                                                                                                           AS vertical_percentage_scrolled_tier,

    IFF(seconds_engaged >= 30 AND relative_vmax >= 25, TRUE, FALSE)                                                               AS was_user_engaged

  FROM page_view_aggregation

)

SELECT
  page_view_data[0]['domain_userid']::VARCHAR                         AS user_snowplow_domain_id,
  page_view_data[0]['network_user_id']::VARCHAR                        AS network_user_id,
  --min_derived_at                                                      AS min_tstamp,
  --max_derived_at                                                      AS max_tstamp,
  page_view_data[0]['session_id']::VARCHAR                            AS session_id,
  page_view_data[0]['session_index']::VARCHAR                         AS session_index,
  web_page_id                                                         AS page_view_id,
  page_view_index,
  page_view_in_session_index,
  max_session_page_view_index,
  page_view_start_at,
  page_view_end_at,
  --page_view_start_local,
  --page_view_end_local,
  seconds_engaged,
  seconds_engaged_tier,
  horizontal_pixels_scrolled,
  vertical_pixels_scrolled,
  horizontal_percentage_scrolled,
  vertical_percentage_scrolled,
  vertical_percentage_scrolled_tier,
  was_user_engaged,
  page_view_data[0]['page_url_scheme']::VARCHAR                       AS page_url_scheme,
  page_view_data[0]['page_url_host']::VARCHAR                         AS page_url_host,
  page_view_data[0]['page_url_port']::VARCHAR                         AS page_url_port,
  page_view_data[0]['page_url_path']::VARCHAR                         AS page_url_path,
  page_view_data[0]['page_url_query']::VARCHAR                        AS page_url_query,
  page_view_data[0]['page_url_fragment']::VARCHAR                     AS page_url_fragment,
  page_view_data[0]['page_title']::VARCHAR                            AS page_title,
  page_url_host || page_url_path                                      AS page_url,
  max_document_width                                                  AS page_width,
  max_document_height                                                 AS page_height,
  page_view_data[0]['referrer_url_scheme']::VARCHAR                   AS referrer_url_scheme,
  page_view_data[0]['referrer_url_host']::VARCHAR                     AS referrer_url_host,
  page_view_data[0]['referrer_url_port']::VARCHAR                     AS referrer_url_port,
  page_view_data[0]['referrer_url_path']::VARCHAR                     AS referrer_url_path,
  page_view_data[0]['referrer_url_query']::VARCHAR                    AS referrer_url_query,
  page_view_data[0]['referrer_url_fragment']::VARCHAR                 AS referrer_url_fragment,
  page_view_data[0]['user_country']::VARCHAR                          AS user_country,
  page_view_data[0]['user_region']::VARCHAR                           AS user_region,
  page_view_data[0]['user_region_name']::VARCHAR                      AS user_region_name,
  page_view_data[0]['user_city']::VARCHAR                             AS user_city,
  page_view_data[0]['user_timezone_name']::VARCHAR                    AS user_timezone_name,
  page_view_data[0]['app_id']::VARCHAR                                AS app_id,
  page_view_data[0]['browser_name']::VARCHAR                          AS browser_name,
  page_view_data[0]['browser_major_version']::VARCHAR                 AS browser_major_version,
  page_view_data[0]['browser_minor_version']::VARCHAR                 AS browser_minor_version,
  page_view_data[0]['os']::VARCHAR                                    AS os,
  page_view_data[0]['os_name']::VARCHAR                               AS os_name,
  max_browser_view_width                                              AS browser_window_width,
  max_browser_view_height                                             AS browser_window_height,
  page_view_data[0]['browser_language']::VARCHAR                      AS browser_language,
  page_view_data[0]['os_manufacturer']::VARCHAR                       AS os_manufacturer,
  page_view_data[0]['os_timezone']::VARCHAR                           AS os_timezone,

  -- in previsou set up timing was only comming from struct events,
  redirect_time_in_ms,
  unload_time_in_ms,
  app_cache_time_in_ms,
  dns_time_in_ms,
  tcp_time_in_ms,
  request_time_in_ms,
  response_time_in_ms,
  processing_time_in_ms,
  dom_loading_to_interactive_time_in_ms,
  dom_interactive_to_complete_time_in_ms,
  onload_time_in_ms,
  total_time_in_ms,

  page_view_data[0]['browser_engine']::VARCHAR                        AS browser_engine,
  page_view_data[0]['device_type']::VARCHAR                           AS device_type,
  page_view_data[0]['is_device_mobile']::VARCHAR                      AS device_is_mobile,
  page_view_data[0]['glm_source']::VARCHAR                            AS glm_source,
  page_view_data[0]['gitlab_standard_environment']::VARCHAR           AS gitlab_standard_environment,
  page_view_data[0]['gitlab_standard_extra']                          AS gitlab_standard_extra,
  page_view_data[0]['gitlab_standard_namespace_id']::INT              AS gitlab_standard_namespace_id,
  page_view_data[0]['gitlab_standard_plan']::VARCHAR                  AS gitlab_standard_plan,
  page_view_data[0]['gitlab_standard_google_analytics_id']::VARCHAR   AS gitlab_standard_google_analytics_id,
  page_view_data[0]['gitlab_standard_project_id']::INT                AS gitlab_standard_project_id,
  page_view_data[0]['gitlab_standard_user_id']::VARCHAR               AS gitlab_standard_user_id,
  page_view_data[0]['gitlab_standard_source']::VARCHAR                AS gitlab_standard_source,
  page_view_data[0]['gitlab_standard_is_gitlab_team_member']::VARCHAR AS gitlab_standard_is_gitlab_team_member,
  page_view_data[0]['referrer_url']::VARCHAR                          AS referrer_url,
  page_view_data[0]['page_url']::VARCHAR                              AS page_url_original,
  IFF(is_last_page_view_in_session, 1, 0)                             AS last_page_view_in_session,
  page_view_data[0]['gitlab_global_user_id']::VARCHAR                 AS gitlab_global_user_id
FROM session_index
