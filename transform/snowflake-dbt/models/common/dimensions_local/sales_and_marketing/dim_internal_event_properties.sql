{{ config(
        materialized = "incremental",
        full_refresh= only_force_full_refresh(),
        tags=['product']
) }}

{{ simple_cte([
    ('events', 'prep_snowplow_unnested_events_all'),
    ('filter_keys', 'internal_events_ping_namespace_filter_keys'),
    ])
}}
, filter_keys_label AS (

  SELECT *
  FROM filter_keys
  WHERE property_name = 'label'

), filter_keys_property AS (

  SELECT *
  FROM filter_keys
  WHERE property_name = 'property'

), filter_keys_value AS (

  SELECT *
  FROM filter_keys
  WHERE property_name = 'value'

), filtered AS (

    SELECT
      dim_behavior_event_sk,
      event_property,
      event_label,
      event_value,
      behavior_at
    FROM events
    LEFT JOIN filter_keys_label
      ON events.event_label = filter_keys_label.filter_name
    LEFT JOIN filter_keys_property
      ON events.event_property = filter_keys_property.filter_name
    LEFT JOIN filter_keys_value
      ON events.event_value = filter_keys_value.filter_name
   WHERE behavior_at >= '2022-08-26 00:00:00'::TIMESTAMP -- no events we need before this date
     AND
      (
        filter_keys_label.filter_name IS NOT NULL
     OR filter_keys_property.filter_name IS NOT NULL
     OR filter_keys_value.filter_name IS NOT NULL
      )

    {% if is_incremental() %}

     AND behavior_at > (SELECT MAX(max_timestamp) FROM {{this}})

    {% endif %}

), final AS (

    SELECT
      dim_behavior_event_sk AS dim_behavior_event_sk,
      event_property        AS event_property,
      event_label           AS event_label,
      event_value           AS event_value,
      MAX(behavior_at)      AS max_timestamp
    FROM filtered
    GROUP BY ALL

)

{{ dbt_audit(
    cte_ref="final",
    created_by="@rbacovic",
    updated_by="@rbacovic",
    created_date="2024-11-14",
    updated_date="2024-11-14"
) }}
