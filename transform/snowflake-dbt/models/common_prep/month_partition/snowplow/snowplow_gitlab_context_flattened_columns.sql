{{config({
    "materialized":"incremental",
    "unique_key": ["schema_name", "column_name", "cleaned_column_path", "field_name"],
    "merge_exclude_columns": ["discovery_event_id", "discovery_date", "discovery_schema_version", "discovery_schema_url"],
    "on_schema_change":"sync_all_columns",
    "full_refresh": only_force_full_refresh(),
    "snowflake_warehouse": generate_warehouse_name('XL')
  })
}}


WITH clean_events as (

    SELECT *
    FROM {{ ref('snowplow_event_counts') }}
    WHERE event_count = 1

),

filtered_source as (

    SELECT
      event_id,
      derived_tstamp::DATE AS derived_tstamp_date,
      TRY_PARSE_JSON(contexts) AS contexts
    {% if target.name not in ("prod") -%}
    
    FROM {{ ref('snowplow_gitlab_good_events_sample_source') }} -- The sample is not always from the current month so given then WHERE conditions this may be a blank tabel

    {%- else %}

    FROM {{ ref('snowplow_gitlab_good_events_source') }}

    {%- endif %}
    INNER JOIN clean_events
      ON event_id = clean_events.clean_event_id
      AND uploaded_at = clean_events.last_uploaded_at
    WHERE app_id IS NOT NULL
      AND TRY_TO_TIMESTAMP(derived_tstamp) IS NOT NULL
      -- Single FILTER with multiple OR conditions
      AND FILTER(
      TRY_PARSE_JSON(contexts):data, 
      val -> val['schema']::VARCHAR LIKE 'iglu:com.gitlab/gitlab_standard/jsonschema/%'
          OR val['schema']::VARCHAR LIKE 'iglu:com.gitlab/gitlab_service_ping/jsonschema/%'
          OR val['schema']::VARCHAR LIKE 'iglu:com.gitlab/gitlab_experiment/jsonschema/%'
          OR val['schema']::VARCHAR LIKE 'iglu:com.gitlab/code_suggestions/jsonschema/%'
          OR val['schema']::VARCHAR LIKE 'iglu:com.gitlab/ide_extension_version/jsonschema/%'
          OR val['schema']::VARCHAR LIKE 'iglu:org.w3/PerformanceTiming/jsonschema/%'
          OR val['schema']::VARCHAR LIKE 'iglu:com.snowplowanalytics.snowplow/web_page/jsonschema/%'
    )[0]['schema']::VARCHAR IS NOT NULL

    -- LIMIT 10000
      -- AND derived_tstamp >= '2025-06-01 00:00:00'
      -- AND derived_tstamp < '2025-07-01'
      -- AND TRY_TO_TIMESTAMP(derived_tstamp) >= '2025-06-11'
    {% if is_incremental() %}

      AND derived_tstamp::DATE > (SELECT MAX(derived_tstamp_date) FROM {{this}})

    {% endif %}

),

base_flatten AS (

  SELECT
    event_id,
    derived_tstamp_date,
    f.seq                                                 AS json_sequence,
    f.key                                                 AS json_key,
    f.path                                                AS json_path,
    f.value                                               AS json_value,
    -- Extract array index for contexts
    REGEXP_SUBSTR(f.path, '\\[([0-9]+)\\]', 1, 1, 'e', 1) AS context_index,
  FROM filtered_source, 
  LATERAL FLATTEN(input => TRY_PARSE_JSON(contexts::VARIANT), recursive => true) f
),

schema_mapping AS (
  SELECT
    json_sequence,
    context_index,
    CASE 
      -- GitLab contexts: iglu:com.gitlab/gitlab_standard/jsonschema/1-1-6
      WHEN json_value::STRING LIKE '%com.gitlab/%' THEN 
        REGEXP_SUBSTR(json_value::STRING, 'com\\.gitlab/([^/]+)/', 1, 1, 'e', 1)
      -- Snowplow contexts: iglu:com.snowplowanalytics.snowplow/web_page/jsonschema/1-0-0  
      WHEN json_value::STRING LIKE '%com.snowplowanalytics.snowplow/%' THEN 
        REGEXP_SUBSTR(json_value::STRING, 'com\\.snowplowanalytics\\.snowplow/([^/]+)/', 1, 1, 'e', 1)
      -- W3 contexts: iglu:org.w3/PerformanceTiming/jsonschema/1-0-0
      WHEN json_value::STRING LIKE '%org.w3/%' THEN 
        REGEXP_SUBSTR(json_value::STRING, 'org\\.w3/([^/]+)/', 1, 1, 'e', 1)
      -- Generic fallback - extract the part after the last slash before /jsonschema
      ELSE 
        REGEXP_SUBSTR(json_value::STRING, '/([^/]+)/jsonschema/', 1, 1, 'e', 1)
    END                                                                                  AS context_name,
    -- Add schema version extraction
    REGEXP_SUBSTR(json_value::STRING, 'jsonschema/([0-9]+-[0-9]+-[0-9]+)', 1, 1, 'e', 1) AS schema_version,
    json_value::STRING                                                                   AS full_schema_url
  FROM base_flatten
  WHERE json_key = 'schema' -- Take the base & flatenned schema records
  AND context_index IS NOT NULL -- Ignore the base schema record
  AND context_name IN (
      'gitlab_standard',
      'gitlab_service_ping',
      'gitlab_experiment',
      'code_suggestions',
      'ide_extension_version',
      'PerformanceTiming',
      'web_page'
  )
),

field_data AS (
  SELECT
    event_id,
    derived_tstamp_date,
    json_sequence,
    context_index,
    json_key,
    json_path,
    json_value
  FROM base_flatten
    WHERE NOT CONTAINS(json_value, '{')
    AND NOT CONTAINS(json_value, '[')
    AND json_key != 'schema'
    AND json_key IS NOT NULL
    -- Exclude purely numeric keys (like '1', '10', '11', '12')
    AND NOT REGEXP_LIKE(json_key, '^[0-9]+$')

)

SELECT
  -- the event that first discovered this field
  field_data.event_id                                                       AS discovery_event_id,
  -- when this field was first seen
  field_data.derived_tstamp_date                                            AS discovery_date,
  -- For incremental logic
  field_data.derived_tstamp_date,
  schema_mapping.context_name                                               AS schema_name,
  schema_mapping.schema_version                                             AS discovery_schema_version,
  schema_mapping.full_schema_url                                            AS discovery_schema_url,
  field_data.json_key                                                       AS column_name,
  REGEXP_REPLACE(
  REGEXP_REPLACE(
    REGEXP_REPLACE(
      REGEXP_REPLACE(field_data.json_path, 'data\\[[0-9]+\\]\\.', ''),  -- Remove data[0].
      '\\[[0-9]+\\]', ''                                        -- Remove [3] completely
    ), 
    '^data\\.', ''                                              -- Remove leading data.
  ),
  '\\.', '_'                                                    -- Replace remaining dots with underscores
)                                                                           AS cleaned_column_path,
  schema_mapping.context_name || '_' || cleaned_column_path                 AS field_name
FROM field_data
INNER JOIN schema_mapping schema_mapping 
  ON field_data.json_sequence = schema_mapping.json_sequence 
  AND field_data.context_index = schema_mapping.context_index
WHERE schema_mapping.context_name IS NOT NULL
QUALIFY ROW_NUMBER() OVER (PARTITION BY schema_name, column_name, cleaned_column_path, field_name ORDER BY derived_tstamp_date DESC) = 1
ORDER BY schema_mapping.context_name, field_data.json_key
