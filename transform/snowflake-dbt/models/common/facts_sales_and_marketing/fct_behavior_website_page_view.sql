{{ config(
        materialized = "incremental",
        unique_key = "fct_behavior_website_page_view_sk",
        on_schema_change='sync_all_columns',
        post_hook=["{{ rolling_window_delete('behavior_at','month',25) }}"],
        tags=['product'],
        snowflake_warehouse=generate_warehouse_name('XL')
) }}

{{
    simple_cte([
    ('page_views', 'prep_snowplow_page_views')
    ])
}},

page_views_w_clean_url AS (

  SELECT
    {{ clean_url('page_url_path') }} AS clean_url_path,
    page_url_path,
    app_id,
    page_url_host,
    gitlab_standard_namespace_id                                                                                                   AS dim_namespace_id,
    gitlab_standard_project_id                                                                                                     AS dim_project_id,
    session_id,
    user_snowplow_domain_id,
    page_view_id                                                                                                       AS event_id,
    'page_view'                                                                                                        AS event_name,
    gitlab_standard_environment,
    gitlab_standard_extra,
    gitlab_standard_google_analytics_id,
    gitlab_standard_namespace_id,
    gitlab_standard_plan,
    gitlab_standard_project_id,
    gitlab_standard_user_id,
    gitlab_global_user_id,
    gitlab_standard_source,
    gitlab_standard_is_gitlab_team_member,
    page_view_start_at,
    page_view_end_at,
    seconds_engaged                                                                                                  AS engaged_seconds,
    total_time_in_ms                                                                                                   AS page_load_time_in_ms,
    page_view_index,
    page_view_in_session_index,
    referrer_url_path,
    page_url_original                                                                                                  AS page_url,
    referrer_url,
    page_url_scheme,
    referrer_url_scheme,
    COALESCE(user_city, 'Unknown')::VARCHAR                                                                             AS user_city,
    COALESCE(user_country, 'Unknown')::VARCHAR                                                                          AS user_country,
    COALESCE(user_region, 'Unknown')::VARCHAR                                                                           AS user_region,
    COALESCE(user_region_name, 'Unknown')::VARCHAR                                                                      AS user_region_name,
    COALESCE(user_timezone_name, 'Unknown')::VARCHAR                                                                    AS user_timezone_name,
    REGEXP_REPLACE(page_url_original, '^https?:\/\/')                                                                   AS page_url_host_path,
    REGEXP_REPLACE(referrer_url, '^https?:\/\/')                                                                        AS referrer_url_host_path
  FROM page_views

  {% if is_incremental() %}

  WHERE page_view_end_at > (SELECT max(page_view_end_at) FROM {{ this }})

  {% endif %}

),

page_views_w_dim AS (

  SELECT
    -- Primary Key
    {{ dbt_utils.generate_surrogate_key(['event_id','page_view_end_at']) }}                                                                                  AS fct_behavior_website_page_view_sk,

    -- Foreign Keys
    {{ dbt_utils.generate_surrogate_key(['page_url', 'app_id', 'page_url_scheme']) }}        AS dim_behavior_website_page_sk,
    {{ dbt_utils.generate_surrogate_key(['referrer_url', 'app_id', 'referrer_url_scheme']) }} AS dim_behavior_referrer_page_sk,
    page_views_w_clean_url.dim_namespace_id,
    page_views_w_clean_url.dim_project_id,

    --Time Attributes
    page_views_w_clean_url.page_view_start_at,
    page_views_w_clean_url.page_view_end_at,
    page_views_w_clean_url.page_view_start_at  AS behavior_at,

    -- Natural Keys
    page_views_w_clean_url.session_id,
    page_views_w_clean_url.event_id,
    page_views_w_clean_url.user_snowplow_domain_id,

    -- GitLab Standard Context
    page_views_w_clean_url.gitlab_standard_environment,
    page_views_w_clean_url.gitlab_standard_extra,
    page_views_w_clean_url.gitlab_standard_google_analytics_id,
    page_views_w_clean_url.gitlab_standard_plan,
    page_views_w_clean_url.gitlab_standard_user_id,
    page_views_w_clean_url.gitlab_standard_source,
    page_views_w_clean_url.gitlab_standard_is_gitlab_team_member,
    page_views_w_clean_url.gitlab_standard_namespace_id,
    page_views_w_clean_url.gitlab_standard_project_id,

    -- User Location Attributes
    page_views_w_clean_url.user_city,
    page_views_w_clean_url.user_country,
    page_views_w_clean_url.user_region,
    page_views_w_clean_url.user_region_name,
    page_views_w_clean_url.user_timezone_name,

    -- Attributes
    page_views_w_clean_url.page_url_path,
    page_views_w_clean_url.page_url,
    page_views_w_clean_url.page_url_host,
    page_views_w_clean_url.referrer_url,
    page_views_w_clean_url.referrer_url_path,
    page_views_w_clean_url.event_name,
    page_views_w_clean_url.engaged_seconds,
    page_views_w_clean_url.page_load_time_in_ms,
    page_views_w_clean_url.page_view_index,
    page_views_w_clean_url.page_view_in_session_index,
    page_views_w_clean_url.page_url_host_path,
    page_views_w_clean_url.clean_url_path,
    page_views_w_clean_url.gitlab_global_user_id
  FROM page_views_w_clean_url

)

SELECT *
FROM page_views_w_dim
