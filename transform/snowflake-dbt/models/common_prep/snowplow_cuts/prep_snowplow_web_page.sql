{{ config(
    materialized = 'incremental',
    unique_key = "event_id",
    post_hook =["{{ rolling_window_delete('behavior_at','month', 37) }}"],
    on_schema_change = "sync_all_columns",
    cluster_by = ['behavior_at::DATE'],
    automatic_clustering = true,
    snowflake_warehouse = generate_warehouse_name('XL')
) }}

{{ simple_cte([
    ('snowplow_events_source', 'snowplow_events_source')
]) }},

filter AS (
SELECT
    -- Core Event Identifiers
    app_id,
    event_id,
    web_page_id,
    event_name,
    behavior_at,
    
    -- User & Session Information
    user_snowplow_domain_id,
    network_user_id,
    session_id,
    session_index,
    
    -- Page URL Information
    page_url,
    page_url_host,
    page_url_path,
    page_url_scheme,
    page_url_port,
    page_url_query,
    page_url_fragment,
    page_title,
    
    -- Referrer URL Information
    referrer_url,
    referrer_url_scheme,
    referrer_url_host,
    referrer_url_port,
    referrer_url_path,
    referrer_url_query,
    referrer_url_fragment,
    
    -- Geographic Information
    user_country,
    user_region,
    user_region_name,
    user_city,
    user_timezone_name,
    
    -- Browser Information
    browser_name,
    browser_major_version,
    browser_minor_version,
    browser_language,
    browser_type,
    browser_engine,
    browser_view_width,
    browser_view_height,
    user_agent,
    
    -- Operating System Information
    os,
    os_name,
    os_manufacturer,
    os_timezone,
    
    -- Device Information
    device_type,
    is_device_mobile,
    device_created_at,
    
    
    -- Document & Viewport Dimensions
    doc_width,
    doc_height,
    pp_xoffset_min,
    pp_xoffset_max,
    pp_yoffset_min,
    pp_yoffset_max,
    
    -- GitLab Standard Context
    gitlab_standard_environment,
    gitlab_standard_extra,
    gitlab_standard_namespace_id,
    gitlab_standard_plan,
    gitlab_standard_google_analytics_id,
    gitlab_standard_project_id,
    gitlab_standard_user_id,
    gitlab_global_user_id,
    gitlab_standard_source,
    gitlab_standard_is_gitlab_team_member,
    
    -- Performance Timing Metrics
    performance_timing_navigationStart,
    performance_timing_redirectStart,
    performance_timing_redirectEnd,
    performance_timing_fetchStart,
    performance_timing_domainLookupStart,
    performance_timing_domainLookupEnd,
    performance_timing_secureConnectionStart,
    performance_timing_connectStart,
    performance_timing_connectEnd,
    performance_timing_requestStart,
    performance_timing_responseStart,
    performance_timing_responseEnd,
    performance_timing_unloadEventStart,
    performance_timing_unloadEventEnd,
    performance_timing_domLoading,
    performance_timing_domInteractive,
    performance_timing_domContentLoadedEventStart,
    performance_timing_domContentLoadedEventEnd,
    performance_timing_domComplete,
    performance_timing_loadEventStart,
    performance_timing_loadEventEnd,
    
    -- Other
    glm_source
    
FROM snowplow_events_source
  WHERE TRUE 
    {% if is_incremental() %}
    AND behavior_at > (SELECT MAX({{ var('incremental_backfill_date', 'behavior_at') }}) FROM {{ this }})
    AND behavior_at <= (SELECT DATEADD(month, 1,  MAX({{ var('incremental_backfill_date', 'behavior_at') }}) )  FROM {{ this }})
    {% else %}
    AND behavior_at <= DATEADD('day', -30,  CURRENT_DATE()) 
    {% endif %}
    AND event_name IN ('page_ping', 'page_view')
    AND session_id IS NOT NULL
    AND session_index IS NOT NULL
    AND user_snowplow_domain_id IS NOT NULL
    AND is_web_bot = FALSE
    AND is_good_snowplow_record = TRUE

)

SELECT *
FROM filter
