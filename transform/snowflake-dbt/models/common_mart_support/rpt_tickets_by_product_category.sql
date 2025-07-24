{% set core_devops_patterns = [
  '%environments%', '%container registry%', '%package registry%', '%ci platform%', 
  '%hosted runners%', '%pipeline authoring%', '%pipeline execution%', '%runner%', 
  '%code creation%', '%code review%', '%editor extensions%', '%remote development%', 
  '%source code%', '%knowledge%', '%optimize%', '%product planning%', '%project management%',
  '%auto_devops%', '%continuous_delivery%', '%deployment_management%', '%environment_management%', 
  '%feature_flags%', '%infrastructure_as_code%', '%release_orchestration%', 
  '%virtual_registry%', '%dependency_firewall%', '%helm_chart_registry%', 
  '%ci_scaling%', '%pipeline_composition%', '%ci_variables%', '%component_catalog%', 
  '%continuous_integration%', '%merge_trains%', '%code_testing%', '%review_apps%', '%job_artifacts%', 
  '%pipeline_reports%', '%fleet_visibility%', '%code_suggestions%', '%code_review_workflow%', 
  '%gitlab_cli%', '%editor_extensions%', '%web_ide%', '%workspaces%', '%source_code_management%', 
  '%wiki%', '%pages%', '%text_editors%', '%markdown%', '%value_stream_management%', '%dora_metrics%', 
  '%devops_reports%', '%portfolio_management%', '%okr_management%', '%design_management%', 
  '%requirements_management%', '%quality_management%', '%team_planning%', '%service_desk%'
] %}

{% set ai_patterns = [
  '%ai framework%', '%ai model validation%', '%custom models%', '%duo chat%', '%duo workflow%', '%dataops%', '%mlops%',
  '%ai_abstraction_layer%', '%ai_evaluation%', '%ai_research%', '%model_personalization%', '%self-hosted_models%', 
  '%duo_chat%', '%duo_workflow%', '%dataops%', '%mlops%', '%ai_agents%'
] %}

{% set monetization_patterns = [
  '%fulfillment platform%', '%provision%', '%subscription management%', '%utilization%', '%acquisition%', '%activation%',
  '%fulfillment_infradev%', '%customersdot_and_quote_to_cash_integrations%', '%fulfillment_internal_admin_tooling%', 
  '%plan_provisioning%', '%add-on_provisioning%', '%user_management%', '%subscription_management%', 
  '%consumables_cost_management%', '%seat_cost_management%', '%acquisition%', '%onboarding%', '%activation%'
] %}

{% set platforms_infrastructure_patterns = [
  '%database frameworks%', '%database operations%', '%durability%', '%git%', '%gitaly%', '%developer tooling%', 
  '%development analytics%', '%engineering productivity%', '%feature readiness%', '%performance enablement%', 
  '%test governance%', '%environment automation%', '%switchboard%', '%us public sector services%', '%framework%', 
  '%gitlab build%', '%gitlab deploy%', '%gitlab release%', '%self managed%', '%cloud connector%', '%foundations%', 
  '%observability%', '%ops%', '%runway%', '%cells infrastructure%', '%geo%', '%organizations%',
  '%database%', '%backup_restore%', '%redis%', '%sidekiq%', '%git%', '%gitaly%', '%dedicated%', '%switchboard%', 
  '%pubsec_services%', '%delivery%', '%build%', '%omnibus_package%', '%cloud_native_installation%', 
  '%cloud_connector%', '%rate_limiting%', '%error_budgets%', '%infra_cost_data%', '%capacity_planning%', 
  '%scalability%', '%runway%', '%cell%', '%geo_replication%', '%disaster_recovery%', '%groups_and_projects%', '%organization%'
] %}

{% set security_patterns = [
  '%composition analysis%', '%dynamic analysis%', '%secret detection%', '%static analysis%', '%vulnerability research%', 
  '%security infrastructure%', '%security insights%', '%security platform management%', '%security policies%', 
  '%authentication%', '%authorization%', '%compliance%', '%pipeline security%',
  '%software_composition_analysis%', '%container_scanning%', '%dynamic_application_security_testing%', 
  '%fuzz_testing%', '%api_security%', '%attack_emulation%', '%secret_detection%', '%static_application_security_testing%', 
  '%code_quality%', '%advisory_database%', '%vulnerability_management%', '%dependency_management%', 
  '%security_testing_configuration%', '%security_asset_inventories%', '%security_testing_integrations%', 
  '%security_policy_management%', '%system_access%', '%user_profile%', '%permissions%', '%instance_resiliency%', 
  '%insider_threat%', '%audit_events%', '%compliance_management%', '%release_evidence%', '%sscs%', 
  '%artifact_security%', '%secrets_management%'
] %}

{% set other_patterns = [
  '%mobile devops%', '%contributor success%', '%infrastructure%', '%technical writing%', '%analytics instrumentation%', 
  '%platform insights%', '%design system%', '%global search%', '%import and integrate%', '%personal productivity%', '%ux paper cuts%',
  '%mobile_devops%', '%service_ping%', '%application_instrumentation%', '%custom_dashboards_foundation%', 
  '%observability%', '%product_analytics%', '%incident_management%', '%on_call_schedule_management%', 
  '%design_system%', '%global_search%', '%code_search%', '%api%', '%integrations%', '%webhooks%', '%importers%', 
  '%internationalization%', '%navigation%', '%settings%', '%notifications%'
] %}

{{ simple_cte([
  ('dim_support_organization', 'dim_support_organization'),
  ('dim_crm_account', 'dim_crm_account'),
  ('dim_issue', 'dim_issue'),
  ('zendesk_fivetran_ticket_source', 'zendesk_fivetran_ticket_source')
]) }},

fct_support_ticket AS (
  SELECT *
  FROM {{ ref('fct_support_ticket') }}
  limit 100000
),

dim_support_ticket AS (
  SELECT *
  FROM {{ ref('dim_support_ticket') }}
  limit 100000
),

ticket_issue_tags AS (
  -- Extract GitLab issue references from support ticket tags
  SELECT 
    fct_support_ticket.dim_support_ticket_id,
    dim_support_ticket.ticket_tags_array,
    
    -- Flatten the tags array and extract issue references
    tag_value.value::STRING AS tag_name,
    
    -- Extract issue IID from different tag formats
    CASE 
      WHEN tag_name LIKE 'gitlab-org_gitlab_issues_%' 
        THEN REGEXP_SUBSTR(tag_name, 'gitlab-org_gitlab_issues_([0-9]+)', 1, 1, 'i', 1)::NUMBER
      WHEN tag_name LIKE 'gitlab-org_customers-gitlab-com_issues_%' 
        THEN REGEXP_SUBSTR(tag_name, 'gitlab-org_customers-gitlab-com_issues_([0-9]+)', 1, 1, 'i', 1)::NUMBER
      WHEN tag_name LIKE 'gitlab-org_%_issues_%' 
        THEN REGEXP_SUBSTR(tag_name, '_issues_([0-9]+)', 1, 1, 'i', 1)::NUMBER
      -- Handle tags like 'issue_278964_5014' format (project_id_issue_iid)
      WHEN tag_name LIKE 'issue_%_%' AND tag_name NOT LIKE '%gitlab-org%'
        THEN REGEXP_SUBSTR(tag_name, 'issue_[0-9]+_([0-9]+)', 1, 1, 'i', 1)::NUMBER
    END AS issue_iid,
    
    -- Extract project_id from tags like 'issue_278964_5014' format
    CASE 
      WHEN tag_name LIKE 'issue_%_%' AND tag_name NOT LIKE '%gitlab-org%'
        THEN REGEXP_SUBSTR(tag_name, 'issue_([0-9]+)_[0-9]+', 1, 1, 'i', 1)::NUMBER
      -- For gitlab-org patterns, we'll need to get project_id from dim_issue
      ELSE NULL
    END AS project_id_from_tag
    
  FROM fct_support_ticket
  INNER JOIN dim_support_ticket
    ON fct_support_ticket.dim_support_ticket_id = dim_support_ticket.dim_support_ticket_id
  INNER JOIN dim_support_organization
    ON fct_support_ticket.dim_support_organization_id = dim_support_organization.dim_support_organization_id,
  LATERAL FLATTEN(dim_support_ticket.ticket_tags_array) AS tag_value
  WHERE dim_support_ticket.ticket_tags_array IS NOT NULL
    AND (
      (tag_name LIKE '%gitlab-org%' 
       AND (tag_name LIKE '%_issues_%' OR tag_name LIKE '%_mergerequests_%'))
      OR (tag_name LIKE 'issue_%_%' AND tag_name NOT LIKE '%gitlab-org%')
    )
),

tickets_with_valid_issues AS (
  -- Filter to only tickets with valid issue references
  SELECT 
    dim_support_ticket_id,
    issue_iid,
    project_id_from_tag
  FROM ticket_issue_tags
  WHERE issue_iid IS NOT NULL
),

issue_labels_parsed AS (
  -- Parse labels from dim_issue to extract group and section
  SELECT 
    dim_issue.issue_id,
    dim_issue.issue_internal_id,
    dim_issue.dim_project_sk,
    dim_issue.issue_title,
    dim_issue.issue_url,
    dim_issue.labels,
    
    -- Extract group from labels (format: "group::group_name")
    MAX(CASE 
        WHEN label_value.value::STRING LIKE 'group::%' 
        THEN REGEXP_SUBSTR(label_value.value::STRING, 'group::(.+)', 1, 1, 'i', 1)
    END) AS issue_group,
    
    -- Extract section from labels (format: "section::section_name") 
    MAX(CASE 
        WHEN label_value.value::STRING LIKE 'section::%' 
        THEN REGEXP_SUBSTR(label_value.value::STRING, 'section::(.+)', 1, 1, 'i', 1)
    END) AS issue_section,
    
    -- Extract all categories and combine them
    LISTAGG(
        CASE 
            WHEN label_value.value::STRING LIKE 'category:%' 
            THEN REGEXP_SUBSTR(label_value.value::STRING, 'category:(.+)', 1, 1, 'i', 1)
        END, ', '
    ) WITHIN GROUP (ORDER BY label_value.value::STRING) AS issue_category
    
  FROM dim_issue,
  LATERAL FLATTEN(dim_issue.labels) AS label_value
  WHERE dim_issue.labels IS NOT NULL
  GROUP BY 
    dim_issue.issue_id,
    dim_issue.issue_internal_id,
    dim_issue.dim_project_sk,
    dim_issue.issue_title,
    dim_issue.issue_url,
    dim_issue.labels
),

final_report AS (
  -- Join tickets with issue data to get group and section information
  SELECT 
    fct_support_ticket.dim_support_ticket_id,
    dim_support_organization.salesforce_account_id,
    
    -- Issue details
    issue_labels_parsed.issue_id,
    tickets_with_valid_issues.issue_iid,
    issue_labels_parsed.issue_title,
    
    -- Group, section, and category from issue labels
    issue_labels_parsed.issue_group,
    issue_labels_parsed.issue_section,
    issue_labels_parsed.issue_category,
    
    -- Additional context
    fct_support_ticket.created_at AS ticket_created_at,
    zendesk_fivetran_ticket_source.ticket_subject,
    zendesk_fivetran_ticket_source.ticket_description,
    
    -- Boolean flags for each product category (can overlap)
    CASE 
      WHEN (
        {%- for pattern in core_devops_patterns -%}
          LOWER(CONCAT(COALESCE(zendesk_fivetran_ticket_source.ticket_subject, ''), ' ', COALESCE(zendesk_fivetran_ticket_source.ticket_description, ''))) LIKE '{{ pattern }}'
          {%- if not loop.last %} OR {% endif -%}
        {%- endfor -%}
      )
      THEN TRUE
      ELSE FALSE
    END AS is_core_devops,
    
    CASE 
      WHEN (
        {%- for pattern in ai_patterns -%}
          LOWER(CONCAT(COALESCE(zendesk_fivetran_ticket_source.ticket_subject, ''), ' ', COALESCE(zendesk_fivetran_ticket_source.ticket_description, ''))) LIKE '{{ pattern }}'
          {%- if not loop.last %} OR {% endif -%}
        {%- endfor -%}
      )
      THEN TRUE
      ELSE FALSE
    END AS is_ai,
    
    CASE 
      WHEN (
        {%- for pattern in monetization_patterns -%}
          LOWER(CONCAT(COALESCE(zendesk_fivetran_ticket_source.ticket_subject, ''), ' ', COALESCE(zendesk_fivetran_ticket_source.ticket_description, ''))) LIKE '{{ pattern }}'
          {%- if not loop.last %} OR {% endif -%}
        {%- endfor -%}
      )
      THEN TRUE
      ELSE FALSE
    END AS is_monetization,
    
    CASE 
      WHEN (
        {%- for pattern in platforms_infrastructure_patterns -%}
          LOWER(CONCAT(COALESCE(zendesk_fivetran_ticket_source.ticket_subject, ''), ' ', COALESCE(zendesk_fivetran_ticket_source.ticket_description, ''))) LIKE '{{ pattern }}'
          {%- if not loop.last %} OR {% endif -%}
        {%- endfor -%}
      )
      THEN TRUE
      ELSE FALSE
    END AS is_platforms_and_infrastructure,
    
    CASE 
      WHEN (
        {%- for pattern in security_patterns -%}
          LOWER(CONCAT(COALESCE(zendesk_fivetran_ticket_source.ticket_subject, ''), ' ', COALESCE(zendesk_fivetran_ticket_source.ticket_description, ''))) LIKE '{{ pattern }}'
          {%- if not loop.last %} OR {% endif -%}
        {%- endfor -%}
      )
      THEN TRUE
      ELSE FALSE
    END AS is_security,
    
    CASE 
      WHEN (
        {%- for pattern in other_patterns -%}
          LOWER(CONCAT(COALESCE(zendesk_fivetran_ticket_source.ticket_subject, ''), ' ', COALESCE(zendesk_fivetran_ticket_source.ticket_description, ''))) LIKE '{{ pattern }}'
          {%- if not loop.last %} OR {% endif -%}
        {%- endfor -%}
      )
      THEN TRUE
      ELSE FALSE
    END AS is_other_product_area
    
  FROM fct_support_ticket 
  LEFT JOIN tickets_with_valid_issues
    ON tickets_with_valid_issues.dim_support_ticket_id = fct_support_ticket.dim_support_ticket_id
  LEFT JOIN dim_support_organization
    ON fct_support_ticket.dim_support_organization_id = dim_support_organization.dim_support_organization_id
  LEFT JOIN zendesk_fivetran_ticket_source
    ON fct_support_ticket.dim_support_ticket_id = zendesk_fivetran_ticket_source.ticket_id
  LEFT JOIN issue_labels_parsed
    ON tickets_with_valid_issues.issue_iid = issue_labels_parsed.issue_internal_id 
    AND COALESCE(tickets_with_valid_issues.project_id_from_tag, issue_labels_parsed.dim_project_sk) = issue_labels_parsed.dim_project_sk
  WHERE dim_support_organization.salesforce_account_id IS NOT NULL
)

SELECT 
  dim_support_ticket_id,
  salesforce_account_id,
  issue_id,
  issue_iid,
  issue_title,
  issue_group,
  issue_section,
  issue_category,
  ticket_created_at,
  
  -- Boolean product category flags
  is_core_devops,
  is_ai,
  is_monetization,
  is_platforms_and_infrastructure,
  is_security,
  is_other_product_area
FROM final_report
ORDER BY dim_support_ticket_id