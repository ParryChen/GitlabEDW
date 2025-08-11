{% set excluded_issue_labels = [
  'group::authentication', 'group::authentication and authorization [deprecated]',
  'group::authorization', 'authentication','trials',
  'duo enterprise trials - gitlab.com', 'duo pro trials - gitlab.com',
  'duo pro trials - self managed', 'ultimate trials for premium customers',
  'gitlab free', 'free user priority', 'free user', 'automation:bot-authored'
] %}

{% set core_devops_patterns_string = "
'%environments%', '%container registry%', '%package registry%', '%ci platform%', '%hosted runners%',
'%pipeline authoring%', '%pipeline execution%', '%runner%', '%code creation%', '%code review%',
'%editor extensions%', '%remote development%', '%source code%', '%knowledge%', '%optimize%',
'%product planning%', '%project management%', '%auto_devops%', '%continuous_delivery%', '%deployment_management%',
'%environment_management%', '%feature_flags%', '%infrastructure_as_code%', '%release_orchestration%', '%virtual_registry%',
'%dependency_firewall%', '%helm_chart_registry%', '%ci_scaling%', '%pipeline_composition%', '%ci_variables%',
'%component_catalog%', '%continuous_integration%', '%merge_trains%', '%code_testing%', '%review_apps%',
'%job_artifacts%', '%pipeline_reports%', '%fleet_visibility%', '%code_suggestions%', '%code_review_workflow%',
'%gitlab_cli%', '%editor_extensions%', '%web_ide%', '%workspaces%', '%source_code_management%',
'%wiki%', '%pages%', '%text_editors%', '%markdown%', '%value_stream_management%',
'%dora_metrics%', '%devops_reports%', '%portfolio_management%', '%okr_management%', '%design_management%',
'%requirements_management%', '%quality_management%', '%team_planning%', '%service_desk%',
'%merge request%', '%deployment%', '%ci pipeline%', '%build pipeline%', '%release pipeline%',
'%code pipeline%', '%test automation%', '%artifact storage%', '%container deployment%', '%helm deployment%'" %}

{% set ai_patterns_string = "
'%ai framework%', '%ai model validation%', '%custom models%', '%duo chat%', '%duo workflow%',
'%dataops%', '%mlops%', '%ai_abstraction_layer%', '%ai_evaluation%', '%ai_research%',
'%model_personalization%', '%self-hosted_models%', '%duo_chat%', '%duo_workflow%', '%ai_agents%',
'%gitlab duo%', '%duo pro%', '%duo enterprise%', '%duo premium%', '%duo trial%'" %}

{% set monetization_patterns_string = "
'%fulfillment platform%', '%provision%', '%subscription management%', '%utilization%', '%acquisition%',
'%activation%', '%fulfillment_infradev%', '%customersdot_and_quote_to_cash_integrations%', '%fulfillment_internal_admin_tooling%', 
'%plan_provisioning%', '%add-on_provisioning%', '%user_management%', '%subscription_management%', '%consumables_cost_management%', 
'%seat_cost_management%', '%acquisition%', '%onboarding%', '%activation%',
'%license%', '%licensing%', '%renewal%', '%billing%', '%invoice%',
'%payment%', '%subscription%', '%plan upgrade%', '%plan downgrade%', '%seat count%',
'%quota exceeded%', '%usage limit%', '%overage%', '%trial%', '%entitlement%'" %}

{% set platforms_infrastructure_patterns_string = "
'%database frameworks%', '%database operations%', '%database performance%', '%durability%', '%gitaly%',
'%developer tooling%', '%development analytics%', '%engineering productivity%', '%feature readiness%', '%performance enablement%',
'%test governance%', '%environment automation%', '%switchboard%', '%us public sector services%', '%gitlab build%',
'%gitlab deploy%', '%gitlab release%', '%self managed%', '%cloud connector%', '%foundations%',
'%observability%', '%runway%', '%cells infrastructure%', '%geo replication%', '%backup_restore%',
'%redis%', '%sidekiq%', '%dedicated infrastructure%', '%gitlab dedicated%', '%pubsec_services%',
'%omnibus_package%', '%cloud_native_installation%', '%rate_limiting%', '%error_budgets%', '%infra_cost_data%',
'%capacity_planning%', '%scalability%', '%cell%', '%disaster_recovery%', '%groups_and_projects%',
'%git clone%', '%git push%', '%git pull%', '%git commit%', '%git merge%',
'%git branch%', '%git repository%', '%git user%', '%git lfs%', '%infrastructure monitoring%',
'%system performance%',
'%upgrade%', '%system upgrade%', '%configuration%', '%server configuration%', '%backup%',
'%system backup%', '%restore%', '%migration%', '%server migration%', '%infrastructure setup%',
'%performance issue%', '%system performance%', '%database migration%', '%ssl certificate%', '%dns configuration%'" %}

{% set security_patterns_string = "
'%composition analysis%', '%dynamic analysis%', '%secret detection%', '%static analysis%', '%vulnerability research%',
'%security infrastructure%', '%security insights%', '%security platform management%', '%security policies%', '%authentication%',
'%authorization%', '%compliance%', '%pipeline security%', '%software_composition_analysis%', '%container_scanning%',
'%dynamic_application_security_testing%', '%fuzz_testing%', '%api_security%', '%attack_emulation%', '%secret_detection%',
'%static_application_security_testing%', '%code_quality%', '%advisory_database%', '%vulnerability_management%', '%dependency_management%',
'%security_testing_configuration%', '%security_asset_inventories%', '%security_testing_integrations%', '%security_policy_management%', '%system_access%',
'%user_profile%', '%permissions%', '%instance_resiliency%', '%insider_threat%', '%audit_events%',
'%compliance_management%', '%release_evidence%', '%sscs%', '%artifact_security%', '%secrets_management%',
'%2fa%', '%two factor%', '%sso%', '%single sign%', '%access control%',
'%permission denied%', '%access denied%', '%unauthorized%', '%security audit%', '%vulnerability scan%'" %}

{% set other_patterns_string = "
'%mobile devops%', '%contributor success%', '%infrastructure%', '%technical writing%', '%analytics instrumentation%',
'%platform insights%', '%design system%', '%global search%', '%import and integrate%', '%personal productivity%',
'%ux paper cuts%', '%mobile_devops%', '%service_ping%', '%application_instrumentation%', '%custom_dashboards_foundation%',
'%observability%', '%product_analytics%', '%incident_management%', '%on_call_schedule_management%', '%design_system%',
'%global_search%', '%code_search%', '%api%', '%integrations%', '%webhooks%',
'%importers%', '%internationalization%', '%navigation%', '%settings%', '%notifications%',
'%email%', '%notification%', '%search%', '%import%', '%export%',
'%user interface%', '%group management%', '%member management%', '%project management%'" %}

{{ simple_cte([
  ('fct_support_ticket', 'fct_support_ticket'),
  ('dim_support_ticket', 'dim_support_ticket'),
  ('dim_support_organization', 'dim_support_organization'),
  ('dim_issue', 'dim_issue'),
  ('zendesk_fivetran_ticket_source', 'zendesk_fivetran_ticket_source'),
  ('dim_namespace', 'dim_namespace')
]) }},

-- Extract ALL GitLab issue references from support ticket tags (not just first of each type)
ticket_issue_tags AS (

  SELECT 
    fct_support_ticket.dim_support_ticket_id,
    dim_support_ticket.ticket_tags_array,
    
    -- Extract issue IID and project info from individual tags
    CASE 
      WHEN tag_value.value::STRING LIKE 'gitlab-org_gitlab_issues_%' 
        THEN REGEXP_SUBSTR(tag_value.value::STRING, 'gitlab-org_gitlab_issues_([0-9]+)', 1, 1, 'i', 1)::NUMBER
      WHEN tag_value.value::STRING LIKE 'gitlab-org_customers-gitlab-com_issues_%' 
        THEN REGEXP_SUBSTR(tag_value.value::STRING, 'gitlab-org_customers-gitlab-com_issues_([0-9]+)', 1, 1, 'i', 1)::NUMBER
      WHEN tag_value.value::STRING LIKE 'gitlab-org_%_issues_%' 
        THEN REGEXP_SUBSTR(tag_value.value::STRING, '_issues_([0-9]+)', 1, 1, 'i', 1)::NUMBER
      WHEN tag_value.value::STRING LIKE 'issue_%_%' AND tag_value.value::STRING NOT LIKE '%gitlab-org%'
        THEN REGEXP_SUBSTR(tag_value.value::STRING, 'issue_[0-9]+_([0-9]+)', 1, 1, 'i', 1)::NUMBER
      ELSE NULL
    END AS issue_iid,
    
    -- Extract project_id from tags like 'issue_278964_5014' format
    CASE 
      WHEN tag_value.value::STRING LIKE 'issue_%_%' AND tag_value.value::STRING NOT LIKE '%gitlab-org%'
        THEN REGEXP_SUBSTR(tag_value.value::STRING, 'issue_([0-9]+)_[0-9]+', 1, 1, 'i', 1)::NUMBER
      ELSE NULL
    END AS project_id_from_tag,
    
    -- Determine the project path from tag pattern
    CASE 
      WHEN tag_value.value::STRING LIKE 'gitlab-org_gitlab_issues_%' THEN 'gitlab'
      WHEN tag_value.value::STRING LIKE 'gitlab-org_customers-gitlab-com_issues_%' THEN 'customers-gitlab-com'
      WHEN tag_value.value::STRING LIKE 'gitlab-org_cli_issues_%' THEN 'cli'
      WHEN tag_value.value::STRING LIKE 'gitlab-org_omnibus-gitlab_issues_%' THEN 'omnibus-gitlab'
      WHEN tag_value.value::STRING LIKE 'gitlab-org_gitlab-runner_issues_%' THEN 'gitlab-runner'
      WHEN tag_value.value::STRING LIKE 'issue_%_%' AND tag_value.value::STRING NOT LIKE '%gitlab-org%' THEN 'from_project_id'
      ELSE 'other'
    END AS project_path_from_tag
    
  FROM fct_support_ticket 
  INNER JOIN dim_support_ticket 
    ON fct_support_ticket.dim_support_ticket_id = dim_support_ticket.dim_support_ticket_id
  INNER JOIN dim_support_organization 
    ON fct_support_ticket.dim_support_organization_id = dim_support_organization.dim_support_organization_id,
  LATERAL FLATTEN(dim_support_ticket.ticket_tags_array) AS tag_value
  WHERE dim_support_ticket.ticket_tags_array IS NOT NULL
    AND (tag_value.value::STRING LIKE '%gitlab-org%' 
      AND (tag_value.value::STRING LIKE '%_issues_%' OR tag_value.value::STRING LIKE '%_mergerequests_%'))
    OR (tag_value.value::STRING LIKE 'issue_%_%' AND tag_value.value::STRING NOT LIKE '%gitlab-org%')

),
-- Filter to only valid issue references
tickets_with_valid_issues AS (

  SELECT 
    dim_support_ticket_id,
    issue_iid,
    project_id_from_tag
  FROM ticket_issue_tags
  WHERE issue_iid IS NOT NULL

),

-- Get only the issues referenced by support tickets
relevant_issues AS (

  SELECT 
    issue_id,
    issue_internal_id,
    dim_project_sk,
    issue_title,
    issue_url,
    labels,
    ultimate_parent_namespace_id  
  FROM dim_issue
  WHERE (issue_internal_id, COALESCE(dim_project_sk, -1)) IN (
    SELECT issue_iid, COALESCE(project_id_from_tag, -1) 
    FROM tickets_with_valid_issues
  )
  -- Filter out excluded labels 
  AND NOT ARRAYS_OVERLAP(labels, [
    {%- for label in excluded_issue_labels -%}
      '{{ label }}'
      {%- if not loop.last %}, {% endif -%}
    {%- endfor -%}
  ])

),
-- Get namespace data only for the issues we need
relevant_namespaces AS (

  SELECT DISTINCT
    ultimate_parent_namespace_id,
    gitlab_plan_is_paid,
    gitlab_plan_title
  FROM dim_namespace
  WHERE ultimate_parent_namespace_id IN (
    SELECT DISTINCT ultimate_parent_namespace_id 
    FROM relevant_issues
    WHERE ultimate_parent_namespace_id IS NOT NULL
  )

),
-- Parse labels from the filtered issues to extract group and section information
issue_labels_parsed AS (

  SELECT 
    relevant_issues.issue_id,
    relevant_issues.issue_internal_id,
    relevant_issues.dim_project_sk,
    relevant_issues.issue_title,
    relevant_issues.issue_url,
    relevant_issues.labels,
    relevant_issues.ultimate_parent_namespace_id,
    -- Extract group from labels (format: "group::group_name")
    MAX(CASE 
      WHEN label_value.value::STRING LIKE 'group::%' 
      THEN REGEXP_SUBSTR(label_value.value::STRING, 'group::(.+)', 1, 1, 'i', 1) END)               AS issue_group,
    -- Extract section from labels (format: "section::section_name") 
    MAX(CASE 
      WHEN label_value.value::STRING LIKE 'section::%' 
      THEN REGEXP_SUBSTR(label_value.value::STRING, 'section::(.+)', 1, 1, 'i', 1) END)             AS issue_section,
    -- Extract customer priority from labels 
    MAX(CASE 
      WHEN label_value.value::STRING LIKE 'customer priority::%' 
      THEN REGEXP_SUBSTR(label_value.value::STRING, 'customer priority::(.+)', 1, 1, 'i', 1) END)   AS customer_priority_label,
    -- Extract all categories and combine them
    LISTAGG(
      CASE 
        WHEN label_value.value::STRING LIKE 'category:%' 
        THEN REGEXP_SUBSTR(label_value.value::STRING, 'category:(.+)', 1, 1, 'i', 1) END, ', ') 
      WITHIN GROUP (ORDER BY label_value.value::STRING)                                             AS issue_category
  FROM relevant_issues ,
  LATERAL FLATTEN(relevant_issues.labels) AS label_value
  GROUP BY 
    relevant_issues.issue_id,
    relevant_issues.issue_internal_id,
    relevant_issues.dim_project_sk,
    relevant_issues.issue_title,
    relevant_issues.issue_url,
    relevant_issues.labels,
    relevant_issues.ultimate_parent_namespace_id

),

final_report AS (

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
    issue_labels_parsed.customer_priority_label,

    -- GitLab plan fields
    relevant_namespaces.gitlab_plan_is_paid,
    relevant_namespaces.gitlab_plan_title,
    
    -- Additional context
    fct_support_ticket.created_at AS ticket_created_at,
    LOWER(CONCAT(
      COALESCE(zendesk_fivetran_ticket_source.ticket_subject, ''), ' ', 
      COALESCE(zendesk_fivetran_ticket_source.ticket_description, ''))
    ) AS ticket_subject_and_description,
    
    -- Boolean flags for each product category (can overlap)
    IFF(ticket_subject_and_description LIKE ANY ({{ core_devops_patterns_string }}), TRUE, FALSE) AS is_core_devops,
    IFF(ticket_subject_and_description LIKE ANY ({{ ai_patterns_string }}), TRUE, FALSE) AS is_ai,
    IFF(ticket_subject_and_description LIKE ANY ({{ monetization_patterns_string }}), TRUE, FALSE) AS is_monetization,
    IFF(ticket_subject_and_description LIKE ANY ({{ platforms_infrastructure_patterns_string }}), TRUE, FALSE) AS is_platforms_and_infrastructure,
    IFF(ticket_subject_and_description LIKE ANY ({{ security_patterns_string }}), TRUE, FALSE) AS is_security,
    IFF(ticket_subject_and_description LIKE ANY ({{ other_patterns_string }}), TRUE, FALSE) AS is_other_product_area
    
  FROM fct_support_ticket 
  LEFT JOIN zendesk_fivetran_ticket_source 
    ON fct_support_ticket.dim_support_ticket_id = zendesk_fivetran_ticket_source.ticket_id
  LEFT JOIN tickets_with_valid_issues 
    ON tickets_with_valid_issues.dim_support_ticket_id = fct_support_ticket.dim_support_ticket_id
  LEFT JOIN dim_support_organization 
    ON fct_support_ticket.dim_support_organization_id = dim_support_organization.dim_support_organization_id
  LEFT JOIN issue_labels_parsed 
    ON tickets_with_valid_issues.issue_iid = issue_labels_parsed.issue_internal_id 
  LEFT JOIN relevant_namespaces 
    ON issue_labels_parsed.ultimate_parent_namespace_id = relevant_namespaces.ultimate_parent_namespace_id
    
  -- Ensure only one row per ticket (pick first issue by issue_id)
  QUALIFY ROW_NUMBER() OVER (
    PARTITION BY fct_support_ticket.dim_support_ticket_id 
    ORDER BY issue_labels_parsed.issue_id
  ) = 1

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
  customer_priority_label,
  ticket_created_at,
  gitlab_plan_is_paid,
  gitlab_plan_title,
  
  -- Boolean product category flags
  is_core_devops,
  is_ai,
  is_monetization,
  is_platforms_and_infrastructure,
  is_security,
  is_other_product_area
FROM final_report
ORDER BY dim_support_ticket_id