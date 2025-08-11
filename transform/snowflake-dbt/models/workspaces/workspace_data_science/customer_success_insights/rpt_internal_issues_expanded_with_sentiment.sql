
--list of issues with corresponding comments
WITH user_epics AS (

SELECT issue_id AS issue_id,
       --MAX(dim_crm_account_id) AS dim_crm_account_id,
       MAX(epic_id) AS epic_id,
       MAX(issue_epic_url) AS issue_epic_url,
       MAX(issue_epic_title) AS issue_epic_title,
       COUNT(DISTINCT(crm_account_name)) AS customer_cnt,
       MAX(upvote_count) AS upvote_count,
       MAX(crm_account_arr) AS crm_account_arr,
       MAX(product_group) AS product_group,
       MAX(product_category) AS product_category,
       MAX(product_stage) AS product_stage,
       MAX(issue_epic_created_date) AS issue_epic_created_date
    FROM PROD.RESTRICTED_SAFE_COMMON_MART_PRODUCT.RPT_USER_REQUEST_CRM_ACCOUNT_ISSUE_EPIC
    GROUP BY issue_id

), internal_issues AS (

SELECT issue_id AS issue_id,
       MAX(issue_iid) AS issue_iid,
       MAX(state) AS state,
       MAX(issue_created_at) AS issue_created_at,
       MAX(issue_closed_at) AS issue_closed_at,
       MAX(issue_updated_at) AS issue_updated_at,
       MAX(issue_description) AS issue_description
     /*  SUM(CASE WHEN labels LIKE '%quality%' THEN 1 ELSE 0 END) AS is_label_quality,
       SUM(CASE WHEN labels LIKE '%section::dev%' THEN 1 ELSE 0 END) AS is_label_section_dev --example of label features, tbd*/
    FROM PROD.WORKSPACE_ENGINEERING.INTERNAL_ISSUES
    WHERE internal_issues.is_part_of_product = TRUE
    AND author_id NOT IN (2741139, 1786152)
    AND author_id NOT IN (SELECT DISTINCT(dim_user_id) FROM PROD.COMMON.DIM_USER WHERE (user_type LIKE '%Bot%') OR (user_name LIKE 'gitlab%' AND user_name LIKE '%bot' AND user_type != 'Human') OR (notification_email_domain = 'noreply.gitlab.com'))
    GROUP BY issue_id

), internal_notes_updated_issue_level AS ( --to mark issues that were recently updated with comments

SELECT DISTINCT(noteable_id) AS noteable_id
    FROM PROD.WORKSPACE_ENGINEERING.INTERNAL_NOTES
    WHERE noteable_type = 'Issue'
    AND system = FALSE
    AND NOT ( LEFT(internal_notes.note, 3) = ':x:' OR
              LEFT(internal_notes.note, 3) = '###' OR
              LEFT(internal_notes.note, 4) = '<!--'
            )
    AND
    (note_created_at >= DATEADD('{period_type}', -'{lookback_period}', '{created_dt}'::DATE)
    OR
    note_updated_at >= DATEADD('{period_type}', -'{lookback_period}', '{updated_dt}'::DATE)
    )
     AND note_author_id NOT IN (2741139, 1786152)  -- bots for overdue issues and adding labels
     AND note_author_id NOT IN (SELECT DISTINCT(dim_user_id) FROM PROD.COMMON.DIM_USER WHERE (user_type LIKE '%Bot%') OR (user_name LIKE 'gitlab%' AND user_name LIKE '%bot' AND user_type != 'Human') OR (notification_email_domain = 'noreply.gitlab.com'))
    AND note NOT LIKE '%This message was generated automatically%' --removes approx 300 comments
 
),  internal_notes_alltime_comment_level AS (

SELECT noteable_id AS noteable_id,
       note_id AS note_id,
       MAX(note) AS comment_content,
       MAX(note_created_at) AS note_created_at,
       MAX(note_updated_at) AS note_updated_at
    FROM PROD.WORKSPACE_ENGINEERING.INTERNAL_NOTES
    WHERE noteable_type = 'Issue'
    AND system = FALSE
    AND NOT ( LEFT(note, 3) = ':x:' OR
              LEFT(note, 3) = '###' OR
              LEFT(note, 4) = '<!--'
            )
     AND note_author_id NOT IN (2741139, 1786152)  -- bots for overdue issues and adding labels
     AND note_author_id NOT IN (SELECT DISTINCT(dim_user_id) FROM PROD.COMMON.DIM_USER WHERE (user_type LIKE '%Bot%') OR (user_name LIKE 'gitlab%' AND user_name LIKE '%bot' AND user_type != 'Human') OR (notification_email_domain = 'noreply.gitlab.com'))
    AND note NOT LIKE '%This message was generated automatically%' --removes approx 300 comments
GROUP BY noteable_id, note_id

 ), sentiment_scores AS (

  SELECT  

      issue_id AS issue_id, 
      sentiment AS sentiment,
      sentiment_score AS sentiment_score, 
      sentiment_summary AS sentiment_summary,
      score_date AS score_date 
  FROM PROD.workspace_data_science.internal_issues_with_sentiment_scores
)

--final features

SELECT DISTINCT

    sentiment.issue_id AS issue_id,
    sentiment.sentiment as sentiment,
    sentiment.sentiment_scores as sentiment_scores,
    sentiment.sentiment_summary as sentiment_summary,
    sentiment.score_date as score_date,
    issues.issue_iid AS issue_iid,
    epics.issue_epic_title AS issue_epic_title,
    epics.issue_epic_url AS issue_epic_url,
    issues.issue_description AS issue_description,
    issues.state AS issue_state,
    issues.issue_created_at AS issue_create_date,
    issues.issue_closed_at AS issue_closed_date,
    issues.issue_updated_at AS issue_updated_at,
    notes_alltime.note_created_at AS comment_created_at,
    notes_alltime.note_updated_at AS comment_updated_at,
    DATEDIFF(days, issues.issue_created_at, '{reference_dt}'::DATE) AS days_since_created,
    DATEDIFF(days, issues.issue_closed_at, '{reference_dt}'::DATE) AS days_since_closed,
    DATEDIFF(days, issues.issue_updated_at, '{reference_dt}'::DATE) AS days_since_updated,
    epics.product_group AS product_group,
    epics.product_category AS product_category,
    epics.product_stage AS product_stage,
    CASE 
    -- Core DevOps
    WHEN epics.product_group IN ('environments', 'container registry', 'package registry', 'ci platform', 'hosted runners', 'pipeline authoring', 'pipeline execution', 'runner', 'code creation', 'code review', 'editor extensions', 'remote development', 'source code', 'knowledge', 'optimize', 'product planning', 'project management') 
         OR epics.product_category IN ('auto_devops', 'continuous_delivery', 'deployment_management', 'environment_management', 'feature_flags', 'infrastructure_as_code', 'release_orchestration', 'container_registry', 'virtual_registry', 'dependency_firewall', 'package_registry', 'helm_chart_registry', 'ci_scaling', 'hosted_runners', 'pipeline_composition', 'ci_variables', 'component_catalog', 'continuous_integration', 'merge_trains', 'code_testing', 'review_apps', 'job_artifacts', 'pipeline_reports', 'runner', 'fleet_visibility', 'code_suggestions', 'code_review_workflow', 'gitlab_cli', 'editor_extensions', 'web_ide', 'workspaces', 'source_code_management', 'wiki', 'pages', 'text_editors', 'markdown', 'value_stream_management', 'dora_metrics', 'devops_reports', 'portfolio_management', 'okr_management', 'design_management', 'requirements_management', 'quality_management', 'team_planning', 'service_desk')
         OR epics.product_stage IN ('deploy', 'package', 'verify', 'create', 'plan') 
    THEN 'Core DevOps'
    
    -- AI
    WHEN epics.product_group IN ('ai framework', 'ai model validation', 'custom models', 'duo chat', 'duo workflow', 'dataops', 'mlops') 
         OR epics.product_category IN ('ai_abstraction_layer', 'ai_evaluation', 'ai_research', 'model_personalization', 'self-hosted_models', 'duo_chat', 'duo_workflow', 'dataops', 'mlops', 'ai_agents')
         OR epics.product_stage IN ('ai-powered', 'modelops')
    THEN 'AI'
    
    -- Monetization
    WHEN epics.product_group IN ('fulfillment platform', 'provision', 'subscription management', 'utilization', 'acquisition', 'activation') 
         OR epics.product_category IN ('fulfillment_infradev', 'customersdot_and_quote_to_cash_integrations', 'fulfillment_internal_admin_tooling', 'plan_provisioning', 'add-on_provisioning', 'user_management', 'subscription_management', 'consumables_cost_management', 'seat_cost_management', 'acquisition', 'onboarding', 'activation')
         OR epics.product_stage IN ('fulfillment', 'growth')
    THEN 'Monetization'
    
    -- Platforms & Infrastructure
    WHEN epics.product_group IN ('database frameworks', 'database operations', 'durability', 'git', 'gitaly', 'developer tooling', 'development analytics', 'engineering productivity', 'feature readiness', 'performance enablement', 'test governance', 'environment automation', 'switchboard', 'us public sector services', 'framework', 'gitlab build', 'gitlab deploy', 'gitlab release', 'self managed', 'cloud connector', 'foundations', 'observability', 'ops', 'runway', 'cells infrastructure', 'geo', 'organizations') 
         OR epics.product_category IN ('database', 'backup_restore', 'redis', 'sidekiq', 'git', 'gitaly', 'dedicated', 'switchboard', 'pubsec_services', 'delivery', 'build', 'omnibus_package', 'cloud_native_installation', 'cloud_connector', 'rate_limiting', 'error_budgets', 'infra_cost_data', 'capacity_planning', 'scalability', 'runway', 'cell', 'geo_replication', 'disaster_recovery', 'groups_and_projects', 'organization')
         OR epics.product_stage IN ('data access', 'developer experience', 'gitlab dedicated', 'gitlab delivery', 'production engineering', 'tenant scale')
    THEN 'Platforms & Infrastructure'
    
    -- Security
    WHEN epics.product_group IN ('composition analysis', 'dynamic analysis', 'secret detection', 'static analysis', 'vulnerability research', 'security infrastructure', 'security insights', 'security platform management', 'security policies', 'authentication', 'authorization', 'compliance', 'pipeline security') 
         OR epics.product_category IN ('software_composition_analysis', 'container_scanning', 'dynamic_application_security_testing', 'fuzz_testing', 'api_security', 'attack_emulation', 'secret_detection', 'static_application_security_testing', 'code_quality', 'advisory_database', 'vulnerability_management', 'dependency_management', 'security_testing_configuration', 'security_asset_inventories', 'security_testing_integrations', 'security_policy_management', 'system_access', 'user_profile', 'permissions', 'instance_resiliency', 'insider_threat', 'audit_events', 'compliance_management', 'release_evidence', 'sscs', 'artifact_security', 'secrets_management')
         OR epics.product_stage IN ('application security testing', 'security risk management', 'software supply chain security')
    THEN 'Security'
    
    -- Other - explicitly handle known "Other" mappings
    WHEN epics.product_group IN ('mobile devops', 'contributor success', 'infrastructure', 'technical writing', 'analytics instrumentation', 'platform insights', 'design system', 'global search', 'import and integrate', 'personal productivity', 'ux paper cuts')
         OR epics.product_category IN ('mobile_devops', 'service_ping', 'application_instrumentation', 'custom_dashboards_foundation', 'observability', 'product_analytics', 'incident_management', 'on_call_schedule_management', 'design_system', 'global_search', 'code_search', 'api', 'integrations', 'webhooks', 'importers', 'internationalization', 'navigation', 'settings', 'notifications')
         OR epics.product_stage IN ('mobile', 'unlisted stage', 'monitor', 'foundations')
    THEN 'Other'
    
    -- Default to 'Other' for everything else (including NULLs)
    ELSE 'Other'
END AS product_area,
    epics.customer_cnt AS customer_cnt,
    epics.upvote_count AS number_of_upvotes,
    COUNT(DISTINCT note_id) AS cnt_comments,
    SUM(CASE WHEN LOWER(notes_alltime.comment_content) LIKE
      ANY ('%github%', '%bitbucket%', '%jenkins%', '%azure', '%svn%', '%microsoft%', '%atlassian%', '%perforce%', '%visual studio%', '%amazon%', '%aws%', '%bamboo%', '%circleci%')
      THEN 1 ELSE 0 END)
    AS is_competitor_mentioned_flag,
    SUM(CASE WHEN
         (LOWER(notes_alltime.comment_content) LIKE ANY ('%gitlab.zendesk%', '%gitlab.salesforce%', '%gitlab.lightning.force%') AND LOWER(notes_alltime.comment_content) LIKE ('%customer%')) --search through customer mentions linked to customer url
          OR
         LOWER(notes_alltime.comment_content) LIKE ANY ('%~customer%', '%~"gitlab premium" customer%', '%~"gitlab ultimate" customer%', '%"~self-managed" customer%', '%~"gitlab dedicated" customer%', '%~"gitlab premium" saas%') --search through customer mentions linked to
    THEN 1 ELSE 0 END) AS is_customer_mentioned_flag,
    SUM(CASE
      WHEN LOWER(notes_alltime.comment_content) = '+1' THEN 1 ELSE 0 END)
    AS is_comment_requesting_plus_1_flag
    /*a.is_label_quality AS is_label_quality,
    a.is_label_section_dev AS is_label_section_dev */
FROM sentiment_scores as sentiment
LEFT JOIN user_epics as epics
ON sentiment.issue_id = epics.issue_id
LEFT JOIN internal_issues as issues
ON sentiment.issue_id = issues.issue_id
LEFT JOIN internal_notes_updated_issue_level as notes --recently updated comments on issue level
ON sentiment.issue_id = notes.noteable_id
LEFT JOIN internal_notes_alltime_comment_level as notes_alltime --comments level
ON sentiment.issue_id = notes_alltime.noteable_id

