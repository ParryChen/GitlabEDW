{{config({
    "materialized":"incremental",
    "incremental_strategy":"delete+insert",
    "unique_key":"session_id",
    "on_schema_change":"sync_all_columns"
  })
}}

WITH relevant_sessions as (

    SELECT DISTINCT session_id
    FROM {{ ref('prep_snowplow_page_views_all') }}

    {% if is_incremental() %}
    WHERE page_view_start > (
            SELECT
            COALESCE(
              MAX(session_start),
              '0001-01-01'    -- a long, long time ago
                ) as start_ts
            FROM {{this}} )
    {% endif %}

),
-- only select sessions that had page views in this time frame
-- this strategy helps us grab _all_ of the page views for these
-- sessions, including the ones that occurred before the
-- MAX(session_start) in the table
web_page_views AS (

    SELECT prep_snowplow_page_views_all.*
    FROM {{ ref('prep_snowplow_page_views_all') }}
    INNER JOIN relevant_sessions USING (session_id)

),

prep AS (

    SELECT
      session_id,

      -- time
      MIN(page_view_start)                                                                            AS session_start,
      MAX(page_view_end)                                                                              AS session_end,

      MIN(page_view_start_local)                                                                      AS session_start_local,
      MAX(page_view_end_local)                                                                        AS session_end_local,

      -- engagement
      COUNT(*)                                                                                        AS page_views,

      SUM(CASE WHEN user_engaged THEN 1 ELSE 0 END)                                                   AS engaged_page_views,

      SUM(time_engaged_in_s)                                                                          AS time_engaged_in_s,

      MAX(CASE WHEN last_page_view_in_session = 1 THEN page_url ELSE NULL END)                        AS exit_page_url, 
      MAX(CASE WHEN last_page_view_in_session = 1 THEN glm_source ELSE NULL END)                      AS glm_source, 
      MAX(CASE WHEN last_page_view_in_session = 1 THEN gsc_environment ELSE NULL END)                 AS gsc_environment, 
      MAX(CASE WHEN last_page_view_in_session = 1 THEN gsc_extra ELSE NULL END)                       AS gsc_extra, 
      MAX(CASE WHEN last_page_view_in_session = 1 THEN gsc_namespace_id ELSE NULL END)                AS gsc_namespace_id, 
      MAX(CASE WHEN last_page_view_in_session = 1 THEN gsc_plan ELSE NULL END)                        AS gsc_plan, 
      MAX(CASE WHEN last_page_view_in_session = 1 THEN gsc_google_analytics_client_id ELSE NULL END)  AS gsc_google_analytics_client_id, 
      MAX(CASE WHEN last_page_view_in_session = 1 THEN gsc_project_id ELSE NULL END)                  AS gsc_project_id, 
      MAX(CASE WHEN last_page_view_in_session = 1 THEN gsc_pseudonymized_user_id ELSE NULL END)       AS gsc_pseudonymized_user_id, 
      MAX(CASE WHEN last_page_view_in_session = 1 THEN gsc_source ELSE NULL END)                      AS gsc_source, 
      MAX(CASE WHEN last_page_view_in_session = 1 THEN gsc_is_gitlab_team_member ELSE NULL END)       AS gsc_is_gitlab_team_member, 
      MAX(CASE WHEN last_page_view_in_session = 1 THEN cf_formid ELSE NULL END)                       AS cf_formid, 
      MAX(CASE WHEN last_page_view_in_session = 1 THEN cf_elementid ELSE NULL END)                    AS cf_elementid, 
      MAX(CASE WHEN last_page_view_in_session = 1 THEN cf_nodename ELSE NULL END)                     AS cf_nodename, 
      MAX(CASE WHEN last_page_view_in_session = 1 THEN cf_type ELSE NULL END)                         AS cf_type, 
      MAX(CASE WHEN last_page_view_in_session = 1 THEN cf_elementclasses ELSE NULL END)               AS cf_elementclasses, 
      MAX(CASE WHEN last_page_view_in_session = 1 THEN cf_value ELSE NULL END)                        AS cf_value, 
      MAX(CASE WHEN last_page_view_in_session = 1 THEN sf_formid ELSE NULL END)                       AS sf_formid, 
      MAX(CASE WHEN last_page_view_in_session = 1 THEN sf_formclasses ELSE NULL END)                  AS sf_formclasses, 
      MAX(CASE WHEN last_page_view_in_session = 1 THEN sf_elements ELSE NULL END)                     AS sf_elements, 
      MAX(CASE WHEN last_page_view_in_session = 1 THEN ff_formid ELSE NULL END)                       AS ff_formid, 
      MAX(CASE WHEN last_page_view_in_session = 1 THEN ff_elementid ELSE NULL END)                    AS ff_elementid, 
      MAX(CASE WHEN last_page_view_in_session = 1 THEN ff_nodename ELSE NULL END)                     AS ff_nodename, 
      MAX(CASE WHEN last_page_view_in_session = 1 THEN ff_elementtype ELSE NULL END)                  AS ff_elementtype, 
      MAX(CASE WHEN last_page_view_in_session = 1 THEN ff_elementclasses ELSE NULL END)               AS ff_elementclasses, 
      MAX(CASE WHEN last_page_view_in_session = 1 THEN ff_value ELSE NULL END)                        AS ff_value, 
      MAX(CASE WHEN last_page_view_in_session = 1 THEN lc_elementid ELSE NULL END)                    AS lc_elementid, 
      MAX(CASE WHEN last_page_view_in_session = 1 THEN lc_elementclasses ELSE NULL END)               AS lc_elementclasses, 
      MAX(CASE WHEN last_page_view_in_session = 1 THEN lc_elementtarget ELSE NULL END)                AS lc_elementtarget, 
      MAX(CASE WHEN last_page_view_in_session = 1 THEN lc_targeturl ELSE NULL END)                    AS lc_targeturl, 
      MAX(CASE WHEN last_page_view_in_session = 1 THEN lc_elementcontent ELSE NULL END)               AS lc_elementcontent, 
      MAX(CASE WHEN last_page_view_in_session = 1 THEN tt_category ELSE NULL END)                     AS tt_category, 
      MAX(CASE WHEN last_page_view_in_session = 1 THEN tt_variable ELSE NULL END)                     AS tt_variable, 
      MAX(CASE WHEN last_page_view_in_session = 1 THEN tt_timing ELSE NULL END)                       AS tt_timing, 
      MAX(CASE WHEN last_page_view_in_session = 1 THEN tt_label ELSE NULL END)                        AS tt_label 
    FROM web_page_views

    GROUP BY 1

),

sessions AS (

    SELECT
      -- user
      web_page_views.user_custom_id,
      web_page_views.user_snowplow_domain_id,
      web_page_views.user_snowplow_crossdomain_id,

      -- sesssion
      web_page_views.session_id,
      web_page_views.session_index,

      -- session: time
      prep.session_start,
      prep.session_end,

      -- session: time in the user's local timezone
      prep.session_start_local,
      prep.session_end_local,

      -- engagement
      prep.page_views,

      prep.engaged_page_views,
      prep.time_engaged_in_s,

      CASE
        WHEN prep.time_engaged_in_s between 0 and 9 
          THEN '0s to 9s'
        WHEN prep.time_engaged_in_s between 10 and 29 
          THEN '10s to 29s'
        WHEN prep.time_engaged_in_s between 30 and 59 
          THEN '30s to 59s'
        WHEN prep.time_engaged_in_s between 60 and 119 
          THEN '60s to 119s'
        WHEN prep.time_engaged_in_s between 120 and 239 
          THEN '120s to 239s'
        WHEN prep.time_engaged_in_s > 239 
          THEN '240s or more'
        ELSE NULL
      END                                             AS time_engaged_in_s_tier,

      CASE 
        WHEN (prep.page_views = 1) 
          THEN TRUE
        ELSE FALSE
      END                                             AS user_bounced,
      CASE 
        WHEN (
            prep.page_views > 2 
            AND prep.time_engaged_in_s > 59) 
             OR prep.engaged_page_views > 0 
          THEN TRUE 
        ELSE FALSE 
      END                                             AS user_engaged,

      -- first page

      web_page_views.page_url                         AS first_page_url,

      web_page_views.page_url_scheme                  AS first_page_url_scheme,
      web_page_views.page_url_host                    AS first_page_url_host,
      web_page_views.page_url_port                    AS first_page_url_port,
      web_page_views.page_url_path                    AS first_page_url_path,
      web_page_views.page_url_query                   AS first_page_url_query,
      web_page_views.page_url_fragment                AS first_page_url_fragment,

      web_page_views.page_title                       AS first_page_title,

      -- last page
      prep.exit_page_url,

      -- referer
      web_page_views.referer_url,

      web_page_views.referer_url_scheme,
      web_page_views.referer_url_host,
      web_page_views.referer_url_port,
      web_page_views.referer_url_path,
      web_page_views.referer_url_query,
      web_page_views.referer_url_fragment,

      web_page_views.referer_medium,
      web_page_views.referer_source,
      web_page_views.referer_term,

      -- marketing
      web_page_views.marketing_medium,
      web_page_views.marketing_source,
      web_page_views.marketing_term,
      web_page_views.marketing_content,
      web_page_views.marketing_campaign,
      web_page_views.marketing_click_id,
      web_page_views.marketing_network,

      -- location
      web_page_views.geo_country,
      web_page_views.geo_region,
      web_page_views.geo_region_name,
      web_page_views.geo_city,
      -- web_page_views.geo_zipcode,
      -- web_page_views.geo_latitude,
      -- web_page_views.geo_longitude,
      web_page_views.geo_timezone, -- can be NULL

      -- ip
      -- web_page_views.ip_address,
      web_page_views.ip_isp,
      web_page_views.ip_organization,
      web_page_views.ip_domain,
      web_page_views.ip_net_speed,

      -- application
      web_page_views.app_id,

      -- browser
      web_page_views.browser,
      web_page_views.browser_name,
      web_page_views.browser_major_version,
      web_page_views.browser_minor_version,
      web_page_views.browser_build_version,
      web_page_views.browser_engine,

      web_page_views.browser_language,

      -- os
      web_page_views.os,
      web_page_views.os_name,
      web_page_views.os_major_version,
      web_page_views.os_minor_version,
      web_page_views.os_build_version,
      web_page_views.os_manufacturer,
      web_page_views.os_timezone,

      -- device
      web_page_views.device,
      web_page_views.device_type,
      web_page_views.device_is_mobile,
      web_page_views.glm_source                       AS first_glm_source,
      prep.glm_source                                 AS last_glm_source,
        
      web_page_views.gsc_environment                  AS first_gsc_environment,
      prep.gsc_environment                            AS last_gsc_environment,
        
      web_page_views.gsc_extra                        AS first_gsc_extra,
      prep.gsc_extra                                  AS last_gsc_extra,
        
      web_page_views.gsc_namespace_id                 AS first_gsc_namespace_id,
      prep.gsc_namespace_id                           AS last_gsc_namespace_id,
        
      web_page_views.gsc_plan                         AS first_gsc_plan,
      prep.gsc_plan                                   AS last_gsc_plan,
        
      web_page_views.gsc_google_analytics_client_id   AS first_gsc_google_analytics_client_id,
      prep.gsc_google_analytics_client_id             AS last_gsc_google_analytics_client_id,
        
      web_page_views.gsc_project_id                   AS first_gsc_project_id,
      prep.gsc_project_id                             AS last_gsc_project_id,
        
      web_page_views.gsc_pseudonymized_user_id        AS first_gsc_pseudonymized_user_id,
      prep.gsc_pseudonymized_user_id                  AS last_gsc_pseudonymized_user_id,
        
      web_page_views.gsc_source                       AS first_gsc_source,
      prep.gsc_source                                 AS last_gsc_source,
        
      web_page_views.gsc_is_gitlab_team_member        AS first_gsc_is_gitlab_team_member,
      prep.gsc_is_gitlab_team_member                  AS last_gsc_is_gitlab_team_member,
        
      web_page_views.cf_formid                        AS first_cf_formid,
      prep.cf_formid                                  AS last_cf_formid,
        
      web_page_views.cf_elementid                     AS first_cf_elementid,
      prep.cf_elementid                               AS last_cf_elementid,
        
      web_page_views.cf_nodename                      AS first_cf_nodename,
      prep.cf_nodename                                AS last_cf_nodename,
        
      web_page_views.cf_type                          AS first_cf_type,
      prep.cf_type                                    AS last_cf_type,
        
      web_page_views.cf_elementclasses                AS first_cf_elementclasses,
      prep.cf_elementclasses                          AS last_cf_elementclasses,
        
      web_page_views.cf_value                         AS first_cf_value,
      prep.cf_value                                   AS last_cf_value,
        
      web_page_views.sf_formid                        AS first_sf_formid,
      prep.sf_formid                                  AS last_sf_formid,
        
      web_page_views.sf_formclasses                   AS first_sf_formclasses,
      prep.sf_formclasses                             AS last_sf_formclasses,
        
      web_page_views.sf_elements                      AS first_sf_elements,
      prep.sf_elements                                AS last_sf_elements,
        
      web_page_views.ff_formid                        AS first_ff_formid,
      prep.ff_formid                                  AS last_ff_formid,
        
      web_page_views.ff_elementid                     AS first_ff_elementid,
      prep.ff_elementid                               AS last_ff_elementid,
        
      web_page_views.ff_nodename                      AS first_ff_nodename,
      prep.ff_nodename                                AS last_ff_nodename,
        
      web_page_views.ff_elementtype                   AS first_ff_elementtype,
      prep.ff_elementtype                             AS last_ff_elementtype,
        
      web_page_views.ff_elementclasses                AS first_ff_elementclasses,
      prep.ff_elementclasses                          AS last_ff_elementclasses,
        
      web_page_views.ff_value                         AS first_ff_value,
      prep.ff_value                                   AS last_ff_value,
        
      web_page_views.lc_elementid                     AS first_lc_elementid,
      prep.lc_elementid                               AS last_lc_elementid,
        
      web_page_views.lc_elementclasses                AS first_lc_elementclasses,
      prep.lc_elementclasses                          AS last_lc_elementclasses,
        
      web_page_views.lc_elementtarget                 AS first_lc_elementtarget,
      prep.lc_elementtarget                           AS last_lc_elementtarget,
        
      web_page_views.lc_targeturl                     AS first_lc_targeturl,
      prep.lc_targeturl                               AS last_lc_targeturl,
        
      web_page_views.lc_elementcontent                AS first_lc_elementcontent,
      prep.lc_elementcontent                          AS last_lc_elementcontent,
        
      web_page_views.tt_category                      AS first_tt_category,
      prep.tt_category                                AS last_tt_category,
        
      web_page_views.tt_variable                      AS first_tt_variable,
      prep.tt_variable                                AS last_tt_variable,
        
      web_page_views.tt_timing                        AS first_tt_timing,
      prep.tt_timing                                  AS last_tt_timing,
        
      web_page_views.tt_label                         AS first_tt_label,
      prep.tt_label                                   AS last_tt_label

    FROM web_page_views
    INNER JOIN prep
      ON web_page_views.session_id = prep.session_id
    WHERE web_page_views.page_view_in_session_index = 1

)

SELECT * 
FROM sessions