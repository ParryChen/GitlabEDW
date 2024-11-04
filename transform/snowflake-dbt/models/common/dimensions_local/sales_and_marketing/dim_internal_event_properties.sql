{{ config(
        materialized = "incremental",
        unique_key = "dim_behavior_event_sk",
        tags=['product']
) }}

{{ simple_cte([
    ('events', 'prep_snowplow_unnested_events_all')
    ])
}}

, final AS (

    SELECT
      dim_behavior_event_sk AS dim_behavior_event_sk,
      event_property        AS event_property,
      event_label           AS event_label,
      event_value           AS event_value,
      MAX(behavior_at)      AS max_timestamp
    FROM events
    WHERE (event_label IN ('instance', 'generic', 'status_checks', 'repository_settings', 'code_quality',
                           'schedule', 'terraform_module', 'conan', 'npm', 'terraform', 'accessibility',
                           'metrics', 'rpm', 'delete_epic', 'helm', 'maven', 'composer', 'project',
                           'Pod', 'Kustomization', 'rubygems', 'nuget', 'license_compliance', 'debian',
                           'template', 'Service', 'exclude', 'test_summary', 'pypi', 'branch_rule_details',
                           'HelmRelease', 'delete_work_item', 'delete_issue', 'delete_merge_request',
                           'security_reports', 'group', 'include', 'golang')
    OR event_property IN ('guest', 'warning', 'user', 'repository_source', 'failed', 'rdoc', 'org',
                          'markdown', 'asciidoc', 'success', 'deploy_token')
    OR event_value IN ('0', '1'))
    AND behavior_at >= '2022-08-26 00:00:00'::TIMESTAMP -- no events we need before this date

    {% if is_incremental() %}
    
    WHERE behavior_at > (SELECT MAX(max_timestamp) FROM {{this}})
    
    {% endif %}

    GROUP BY ALL
)

{{ dbt_audit(
    cte_ref="final",
    created_by="@rbacovic",
    updated_by="@rbacovic",
    created_date="2024-11-04",
    updated_date="2024-11-04"
) }}
