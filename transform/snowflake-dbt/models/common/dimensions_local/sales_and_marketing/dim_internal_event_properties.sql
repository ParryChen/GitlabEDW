{{ config(
        materialized = "incremental",
        unique_key = "dim_behavior_event_sk",
        tags=['product']
) }}

{{ simple_cte([
    ('events', 'prep_snowplow_unnested_events_all'),
    ('filter_keys', 'internal_events_ping_namespace_filter_keys')
    ])
}}
, filtered AS (

    SELECT
      dim_behavior_event_sk,
      event_property,
      event_label,
      event_value,
      behavior_at
    FROM events
    WHERE
      (event_label    IN (SELECT filter_name
                            FROM filter_keys
                           WHERE property_name = 'label')
    OR event_property IN (SELECT filter_name
                            FROM filter_keys
                           WHERE property_name = 'property')
    OR event_value    IN (SELECT filter_name
                            FROM filter_keys
                           WHERE property_name = 'value')
      )
    AND behavior_at >= '2022-08-26 00:00:00'::TIMESTAMP -- no events we need before this date

    {% if is_incremental() %}

    AND behavior_at > (SELECT MAX(max_timestamp) FROM {{this}})

    {% endif %}

)
, final AS (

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
    created_date="2024-11-04",
    updated_date="2024-11-04"
) }}
