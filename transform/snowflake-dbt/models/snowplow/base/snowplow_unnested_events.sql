
WITH unioned AS (

     SELECT *
     FROM {{ ref('snowplow_gitlab_events') }}

     UNION ALL

     SELECT *
     FROM {{ ref('snowplow_fishtown_unnested_events') }}

)

SELECT *
FROM unioned
ORDER BY true_tstamp