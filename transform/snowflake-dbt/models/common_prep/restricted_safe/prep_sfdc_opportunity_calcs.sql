{{
  config(
    tags=['six_hourly']
  )
}}
WITH source AS (
  SELECT *
  FROM {{ ref('sfdc_opportunity_snapshots_source', v=2) }}
  QUALIFY ROW_NUMBER() OVER (PARTITION BY dbt_valid_from::DATE, opportunity_id ORDER BY dbt_valid_from DESC) = 1
),

calculations AS (

  SELECT
    *,
    IFF(stage_name IN (
      '8-Closed Lost',
      'Closed Lost',
      '9-Unqualified',
      'Closed Won',
      '10-Duplicate'
    ), FALSE, TRUE) AS is_open,
    CASE
      WHEN stage_name NOT IN
        ('8-Closed Lost', '9-Unqualified', 'Closed Won', '10-Duplicate') -- OPEN DEAL
        THEN 'Open Deal'
      WHEN stage_name IN ('8-Closed Lost') -- CLOSED LOST DEAL and no Net IACV
        AND net_incremental_acv = 0
        THEN 'Closed Lost no Net IACV'
      WHEN stage_name IN ('8-Closed Lost', 'Closed Won') -- REST of CLOSED DEAL
        THEN 'Rest of Closed Deal'
    END             AS net_arr_source,
    CASE
      WHEN LOWER(user_segment) = 'smb' THEN 'SMB'
      WHEN LOWER(user_segment) LIKE ('mid%market') THEN 'Mid-Market'
      WHEN LOWER(user_segment) = 'public sector' THEN 'PubSec'
      WHEN LOWER(user_segment) = 'pubsec' THEN 'PubSec'
      WHEN LOWER(user_segment) = 'unknown' THEN 'SMB'
      WHEN LOWER(user_segment) IS NULL THEN 'SMB'
      WHEN LOWER(user_segment) = 'mm' THEN 'Mid-Market'
      WHEN LOWER(user_segment) = 'lrg' THEN 'Large'
      WHEN LOWER(user_segment) = 'jihu' THEN 'JiHu'
      WHEN user_segment IS NOT NULL THEN user_segment
    END::VARCHAR    AS user_segment_stamped
  FROM source

)

SELECT *
FROM calculations
