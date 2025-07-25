{{config({
    "materialized":"incremental",
    "unique_key": "field_name",
    "merge_exclude_columns": ["discovery_event_id", "discovery_date", "discovery_schema_version", "discovery_schema_url"],
    "on_schema_change":"sync_all_columns",
    "full_refresh": only_force_full_refresh(),
    "snowflake_warehouse": generate_warehouse_name('XL')
  })
}}

WITH filtered_source as (

    SELECT
      event_id,
      derived_tstamp::DATE                                                          AS derived_tstamp_date,
      -- Parse JSON once and filter contexts early
      FILTER(
        TRY_PARSE_JSON(contexts):data,
        val -> val['schema']::VARCHAR LIKE 'iglu:com.gitlab/%'
            OR val['schema']::VARCHAR LIKE 'iglu:org.w3/%'
            OR val['schema']::VARCHAR LIKE 'iglu:com.snowplowanalytics.snowplow/%'
      )                                                                             AS filtered_contexts
    {% if target.name not in ("prod") -%}
      FROM {{ ref('snowplow_gitlab_good_events_sample_source') }}
    {%- else %}
      FROM {{ ref('snowplow_gitlab_good_events_source') }}
    {%- endif %}
    WHERE TRY_TO_TIMESTAMP(derived_tstamp) IS NOT NULL
    -- For partition pruning, only select the current month date ranges
    AND derived_tstamp >= '{{ get_start_date() }}'
    AND derived_tstamp < '{{ get_end_date() }}'
    {% if is_incremental() %}

      AND derived_tstamp > (SELECT MAX(derived_tstamp_date)::VARCHAR FROM {{ this }})

    {% endif %}
    AND app_id is NOT NULL
    AND contexts IS NOT NULL
    -- Pre-filter to reduce data volume
    AND ARRAY_SIZE(filtered_contexts) > 0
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
  LATERAL FLATTEN(input => filtered_contexts, recursive => true) f
  WHERE f.key IS NOT NULL
),

schema_mapping AS (
  SELECT
    json_sequence,
    context_index,
    CASE 
      WHEN json_value::VARCHAR LIKE '%com.gitlab/gitlab_standard/%' THEN 'gitlab_standard'
      WHEN json_value::VARCHAR LIKE '%com.gitlab/gitlab_service_ping/%' THEN 'gitlab_service_ping'
      WHEN json_value::VARCHAR LIKE '%com.gitlab/gitlab_experiment/%' THEN 'gitlab_experiment'
      WHEN json_value::VARCHAR LIKE '%com.gitlab/code_suggestions_context/%' THEN 'code_suggestions_context'
      WHEN json_value::VARCHAR LIKE '%com.gitlab/ide_extension_version/%' THEN 'ide_extension_version'
      WHEN json_value::VARCHAR LIKE '%org.w3/PerformanceTiming/%' THEN 'PerformanceTiming'
      WHEN json_value::VARCHAR LIKE '%com.snowplowanalytics.snowplow/web_page/%' THEN 'web_page'
    END                                                                                                       AS context_name,
    -- Add schema version extraction
    REGEXP_SUBSTR(json_value::VARCHAR, 'jsonschema/([0-9]+-[0-9]+-[0-9]+)', 1, 1, 'e', 1)                     AS schema_version,
    json_value::VARCHAR                                                                                       AS full_schema_url
  FROM base_flatten
  WHERE json_key = 'schema' -- Take the base & flatenned schema records
  AND context_index IS NOT NULL -- Ignore the base schema record
  AND context_name IS NOT NULL  -- Filter out non-matching schemas immediately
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
  WHERE json_key != 'schema'
    AND json_key IS NOT NULL
    -- Exclude purely numeric keys (like '1', '10', '11', '12')
    AND NOT REGEXP_LIKE(json_key, '^[0-9]+$') 
    AND NOT CONTAINS(json_value, '{') -- Exclude objects
    AND NOT CONTAINS(json_value, '[')  -- Exclude arrays
)

joined AS (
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
    TYPEOF(field_data.json_value)                                             AS column_data_type,
    REGEXP_REPLACE(
    REGEXP_REPLACE(
      REGEXP_REPLACE(json_path, '^\\[[0-9]+\\]\\.data\\.', ''),  -- Remove [0].data.
      '\\[[0-9]+\\]', ''                                         -- Remove all [0], [1], etc.
    ),
    '\\.', '_'                                                   -- Replace dots with underscores
    )                                                                         AS cleaned_column_path,
    -- Convert camelCase to snake_case
    LOWER(
      REGEXP_REPLACE(schema_mapping.context_name, '([A-Z])', '_\\1', 2)
    ) || '_' || 
    LOWER(
      REGEXP_REPLACE(cleaned_column_path, '([A-Z])', '_\\1', 2)
    )                                                                         AS field_name
  FROM field_data
  INNER JOIN schema_mapping 
    ON field_data.json_sequence = schema_mapping.json_sequence 
    AND field_data.context_index = schema_mapping.context_index
  WHERE schema_mapping.context_name IS NOT NULL
  QUALIFY ROW_NUMBER() OVER (PARTITION BY field_name ORDER BY derived_tstamp_date DESC) = 1
)

SELECT *
FROM joined
-- Exclude unwanted fields
WHERE NOT EXISTS (
    SELECT 1 FROM {{ ref('snowplow_gitlab_context_field_exclusions') }} excl
    WHERE excl.schema_name = joined.schema_name
      AND excl.column_name = joined.column_name
  )
