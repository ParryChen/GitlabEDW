{{ config({
    "materialized": "incremental",
    "unique_key": "ga_4_event_primary_key",
    "on_schema_change": "sync_all_columns"
    })
}}

WITH events_source AS (

    SELECT *
    FROM {{ ref('google_analytics_4_events_source') }}
    WHERE (session_engaged IN ('0','1') OR session_engaged IS NULL)
      AND (ga_session_id REGEXP '^[0-9]+$' OR ga_session_id IS NULL)  
      AND (ga_session_number REGEXP '^[0-9]+$' OR ga_session_number IS NULL)
      AND (user_pseudo_id != '40281114.1738746614' OR user_pseudo_id IS NULL)

    {% if is_incremental() %}
      AND date_part >= (SELECT MAX(date_part) FROM {{ this }})
    {% endif %}

), 

-- Load all channel terms from a single seed file
channel_terms AS (
    SELECT * FROM {{ ref('google_analytics_4_events_channel_seed') }}
),

-- Match source terms to channels
source_matches AS (
    SELECT 
        events_source.ga_session_id,
        events_source.user_pseudo_id,
        MAX(channel_terms.channel_category) AS matched_channel
    FROM events_source
    JOIN channel_terms
        ON events_source.source IS NOT NULL 
          AND CONTAINS(LOWER(events_source.source), channel_terms.source)
          AND events_source.medium IS NOT NULL
          AND CONTAINS(LOWER(events_source.medium), channel_terms.medium)
    GROUP BY 1,2
),

-- Apply channel classification logic
classified AS (
    SELECT 
        events_source.*,
        CASE
            -- Direct traffic (no source or medium)
            WHEN LOWER(events_source.medium) IS NULL AND LOWER(events_source.source) IS NULL AND NOT CONTAINS(events_source.page_referrer, 'gitlab.com')
            THEN 'referral'
            WHEN LOWER(events_source.medium) IS NULL AND LOWER(events_source.source) IS NULL
            THEN 'direct'
            
            -- Email medium or source
            WHEN CONTAINS(LOWER(events_source.medium), 'email') OR CONTAINS(LOWER(events_source.source), 'email')
            THEN 'email'
            
            -- Display mediums
            WHEN CONTAINS(LOWER(events_source.medium), 'cpm') 
                OR CONTAINS(LOWER(events_source.medium), 'display')
                OR LOWER(events_source.medium) = 'banner'
                OR (LOWER(events_source.source) = 'bsa' AND LOWER(events_source.medium) = 'banner')
                OR (LOWER(events_source.source) = 'google' AND LOWER(events_source.medium) = 'cpc' AND CONTAINS(LOWER(events_source.campaign), 'youtube'))
                OR (LOWER(events_source.source) = 'google' AND LOWER(events_source.medium) = 'cpc' AND CONTAINS(LOWER(events_source.campaign), 'display'))
                OR (LOWER(events_source.source) = 'bidtellect' AND LOWER(events_source.medium) = 'cpc')
            THEN 'display'
            
            -- Paid search
            WHEN (LOWER(events_source.source) = 'capterra' AND LOWER(events_source.medium) = 'cpc')
                OR (LOWER(events_source.source) = 'getapp' AND LOWER(events_source.medium) = 'cpc')
                OR (LOWER(events_source.source) IS NOT NULL AND CONTAINS(LOWER(events_source.medium), 'cpc'))
            THEN 'paid search'
            
            -- Paid social
            WHEN CONTAINS(LOWER(events_source.medium), 'paidsocial')
            THEN 'paid social'
            
            -- Organic search
            WHEN LOWER(events_source.medium) = 'organic'
                OR (LOWER(events_source.medium) = 'referral' AND LOWER(events_source.source) IN ('yandex', 'bing', 'yahoo', 'msn', 'sogou', 'baidu', 'lens.google.com', 'naver.com', 'so.com', 'news.google.com', 'search.google.com', 'poczta.onet.pl', 'websearch.rakuten.co.jp', 'duckduckgo.com'))
            THEN 'organic search'
            
            -- For pattern matches in seed file, use the matched channel
            WHEN source_matches.matched_channel IS NOT NULL
            THEN source_matches.matched_channel
            
            -- Generic referral
            WHEN events_source.source IS NOT NULL AND LOWER(events_source.medium) = 'referral'
            THEN 'referral'
            
            -- Default for unassigned
            WHEN events_source.source IS NOT NULL OR LOWER(events_source.source) = 'other'
            THEN 'unassigned'
            
            ELSE 'Missing Channel Grouping'
        END AS channel
    FROM events_source
    LEFT JOIN source_matches 
        ON events_source.ga_session_id = source_matches.ga_session_id 
        AND events_source.user_pseudo_id = source_matches.user_pseudo_id
),

-- Add surrogate key in final step
final AS (

    SELECT DISTINCT
        classified.*,
        {{ dbt_utils.generate_surrogate_key(['ga_session_id','user_pseudo_id','event_timestamp','event_name','variant__items','engagement_time_msec','variant__event_params','variant__user_properties'])}} AS ga_4_event_primary_key
    FROM classified
)

SELECT *
FROM final