{{ config(
    materialized='table',
) }}

WITH mart_ping_instance_metric_monthly AS (

    SELECT *
    FROM {{ ref('mart_ping_instance_metric_monthly') }}
    WHERE ping_product_tier = 'Free' 
        AND ping_deployment_type = 'Self-Managed'
        AND host_name <> 'gitlab.example.com'
        AND ping_created_date_month >= DATEADD('month', -3, DATE_TRUNC('month', CURRENT_DATE))

), metrics AS (

    SELECT 
        dim_installation_id,

        -- Security scanning metrics
        MAX(CASE WHEN METRICS_PATH = 'counts.secret_detection_jobs' 
            THEN MONTHLY_METRIC_VALUE ELSE 0 END) as secret_detection_jobs,
        MAX(CASE WHEN METRICS_PATH = 'counts.sast_jobs' 
            THEN MONTHLY_METRIC_VALUE ELSE 0 END) as sast_jobs,
        MAX(CASE WHEN METRICS_PATH = 'counts.container_scanning_jobs' 
            THEN MONTHLY_METRIC_VALUE ELSE 0 END) as container_scanning_jobs,
        MAX(CASE WHEN METRICS_PATH = 'counts.dependency_scanning_jobs' 
            THEN MONTHLY_METRIC_VALUE ELSE 0 END) as dependency_scanning_jobs,
        
        -- Security review metrics
        MAX(CASE WHEN METRICS_PATH = 'counts.i_code_review_merge_request_widget_security_reports_count_view' 
            THEN MONTHLY_METRIC_VALUE ELSE 0 END) as security_report_views,
            
        -- Additional security indicators
        MAX(CASE WHEN METRICS_PATH = 'counts.projects_sonarqube_active' 
            THEN MONTHLY_METRIC_VALUE ELSE 0 END) as sonarqube_active,
        MAX(CASE WHEN METRICS_PATH = 'counts.projects_with_repositories_enabled' 
            THEN MONTHLY_METRIC_VALUE ELSE 0 END) as repos_with_security,

        -- Pipeline volume metrics
        MAX(CASE WHEN METRICS_PATH = 'counts.ci_internal_pipelines' 
            THEN MONTHLY_METRIC_VALUE ELSE 0 END) as internal_pipelines,
        MAX(CASE WHEN METRICS_PATH = 'counts.ci_builds' 
            THEN MONTHLY_METRIC_VALUE ELSE 0 END) as ci_builds,
        MAX(CASE WHEN METRICS_PATH = 'counts.ci_external_pipelines' 
            THEN MONTHLY_METRIC_VALUE ELSE 0 END) as external_pipelines,
        
        -- Multi-project complexity metrics
        MAX(CASE WHEN METRICS_PATH = 'counts.ci_triggers' 
            THEN MONTHLY_METRIC_VALUE ELSE 0 END) as ci_triggers,
        MAX(CASE WHEN METRICS_PATH = 'counts.web_hooks' 
            THEN MONTHLY_METRIC_VALUE ELSE 0 END) as webhooks,
        
        -- Runner infrastructure metrics
        MAX(CASE WHEN METRICS_PATH = 'counts.ci_runners_project_type_active' 
            THEN MONTHLY_METRIC_VALUE ELSE 0 END) as project_runners,
        MAX(CASE WHEN METRICS_PATH = 'counts.ci_runners_instance_type_active' 
            THEN MONTHLY_METRIC_VALUE ELSE 0 END) as instance_runners,
        
        -- Deployment metrics
        -- MAX(CASE WHEN METRICS_PATH = 'counts.environments' 
        --     THEN MONTHLY_METRIC_VALUE ELSE 0 END) as environment_count,
        MAX(CASE WHEN METRICS_PATH = 'counts.successful_deployments' 
            THEN MONTHLY_METRIC_VALUE ELSE 0 END) as successful_deployments,
        
        -- Configuration complexity indicators
        MAX(CASE WHEN METRICS_PATH = 'counts.ci_pipeline_config_repository' 
            THEN MONTHLY_METRIC_VALUE ELSE 0 END) as pipeline_configs,
        MAX(CASE WHEN METRICS_PATH = 'counts.ci_pipeline_schedules' 
            THEN MONTHLY_METRIC_VALUE ELSE 0 END) as pipeline_schedules,

        -- User activity metrics
        MAX(CASE WHEN METRICS_PATH = 'counts.notes' 
            THEN MONTHLY_METRIC_VALUE ELSE 0 END) as total_notes,
        MAX(CASE WHEN METRICS_PATH = 'counts.merge_requests' 
            THEN MONTHLY_METRIC_VALUE ELSE 0 END) as total_merge_requests,
            
        -- Code review metrics
        MAX(CASE WHEN METRICS_PATH = 'redis_hll_counters.code_review.i_code_review_user_reviewers_changed_monthly' 
            THEN MONTHLY_METRIC_VALUE ELSE 0 END) as unique_reviewers,
        MAX(CASE WHEN METRICS_PATH = 'counts.projects_with_repositories_enabled' 
            THEN MONTHLY_METRIC_VALUE ELSE 0 END) as active_projects,
        MAX(CASE WHEN METRICS_PATH = 'counts.protected_branches' 
            THEN MONTHLY_METRIC_VALUE ELSE 0 END) as protected_branches,
            
        -- Team collaboration metrics
        MAX(CASE WHEN METRICS_PATH = 'counts.merge_requests_with_approval_rules' 
            THEN MONTHLY_METRIC_VALUE ELSE 0 END) as mr_with_approval_rules,
        MAX(CASE WHEN METRICS_PATH = 'counts.unique_users_all' 
            THEN MONTHLY_METRIC_VALUE ELSE 0 END) as monthly_active_users,
            
        -- Review complexity metrics
        MAX(CASE WHEN METRICS_PATH = 'counts.open_merge_requests' 
            THEN MONTHLY_METRIC_VALUE ELSE 0 END) as open_merge_requests,
        MAX(CASE WHEN METRICS_PATH = 'counts.merged_merge_requests' 
            THEN MONTHLY_METRIC_VALUE ELSE 0 END) as merged_merge_requests,

        -- Deployment metrics
        MAX(CASE WHEN METRICS_PATH = 'counts.deployments' 
            THEN MONTHLY_METRIC_VALUE ELSE 0 END) as total_deployments,
        MAX(CASE WHEN METRICS_PATH = 'counts.successful_deployments' 
            THEN MONTHLY_METRIC_VALUE ELSE 0 END) as successful_deployments,
        MAX(CASE WHEN METRICS_PATH = 'counts.failed_deployments' 
            THEN MONTHLY_METRIC_VALUE ELSE 0 END) as failed_deployments,
        
        -- Environment and cluster metrics
        MAX(CASE WHEN METRICS_PATH = 'counts.environments' 
            THEN MONTHLY_METRIC_VALUE ELSE 0 END) as environment_count,
        MAX(CASE WHEN METRICS_PATH = 'counts.clusters' 
            THEN MONTHLY_METRIC_VALUE ELSE 0 END) as cluster_count,
        MAX(CASE WHEN METRICS_PATH = 'counts.clusters_enabled' 
            THEN MONTHLY_METRIC_VALUE ELSE 0 END) as enabled_clusters,
        
        -- Infrastructure integration metrics
        MAX(CASE WHEN METRICS_PATH = 'counts.clusters_applications_prometheus' 
            THEN MONTHLY_METRIC_VALUE ELSE 0 END) as prometheus_enabled,
        MAX(CASE WHEN METRICS_PATH = 'counts.clusters_applications_runner' 
            THEN MONTHLY_METRIC_VALUE ELSE 0 END) as runner_enabled,
        
        -- Usage pattern metrics
        MAX(CASE WHEN METRICS_PATH = 'redis_hll_counters.ci_users.ci_users_executing_deployment_job_monthly' 
            THEN MONTHLY_METRIC_VALUE ELSE 0 END) as active_deployers,
        
        -- Business critical features
        MAX(CASE WHEN METRICS_PATH = 'counts.terraform_states' 
            THEN MONTHLY_METRIC_VALUE ELSE 0 END) as terraform_states,
        MAX(CASE WHEN METRICS_PATH = 'counts.kubernetes_agents' 
            THEN MONTHLY_METRIC_VALUE ELSE 0 END) as k8s_agents,

        -- Integration volume metrics
        MAX(CASE WHEN METRICS_PATH = 'counts.web_hooks' 
            THEN MONTHLY_METRIC_VALUE ELSE 0 END) as webhook_count,
        
        -- CI/CD tool metrics
        MAX(CASE WHEN METRICS_PATH = 'counts.projects_jenkins_active' 
            THEN MONTHLY_METRIC_VALUE ELSE 0 END) as jenkins_active,
        MAX(CASE WHEN METRICS_PATH = 'counts.projects_bamboo_active' 
            THEN MONTHLY_METRIC_VALUE ELSE 0 END) as bamboo_active,
        MAX(CASE WHEN METRICS_PATH = 'counts.projects_teamcity_active' 
            THEN MONTHLY_METRIC_VALUE ELSE 0 END) as teamcity_active,
        MAX(CASE WHEN METRICS_PATH = 'counts.projects_drone_ci_active' 
            THEN MONTHLY_METRIC_VALUE ELSE 0 END) as droneci_active,
        
        -- Package registry metrics
        MAX(CASE WHEN METRICS_PATH = 'counts.package_events_i_package_npm_pull_package' 
            THEN MONTHLY_METRIC_VALUE ELSE 0 END) as npm_packages,
        MAX(CASE WHEN METRICS_PATH = 'counts.package_events_i_package_maven_pull_package' 
            THEN MONTHLY_METRIC_VALUE ELSE 0 END) as maven_packages,
        MAX(CASE WHEN METRICS_PATH = 'counts.package_events_i_package_pypi_pull_package' 
            THEN MONTHLY_METRIC_VALUE ELSE 0 END) as pypi_packages,
        MAX(CASE WHEN METRICS_PATH = 'counts.package_events_i_container_registry_pull_package' 
            THEN MONTHLY_METRIC_VALUE ELSE 0 END) as container_images,
        MAX(CASE WHEN METRICS_PATH = 'counts.package_events_i_package_helm_pull_chart' 
            THEN MONTHLY_METRIC_VALUE ELSE 0 END) as helm_charts,
        
        -- Communication tool metrics
        MAX(CASE WHEN METRICS_PATH = 'counts.projects_slack_active' 
            THEN MONTHLY_METRIC_VALUE ELSE 0 END) as slack_active,
        MAX(CASE WHEN METRICS_PATH = 'counts.projects_microsoft_teams_active' 
            THEN MONTHLY_METRIC_VALUE ELSE 0 END) as teams_active,
        MAX(CASE WHEN METRICS_PATH = 'counts.projects_discord_active' 
            THEN MONTHLY_METRIC_VALUE ELSE 0 END) as discord_active,
        MAX(CASE WHEN METRICS_PATH = 'counts.projects_mattermost_active' 
            THEN MONTHLY_METRIC_VALUE ELSE 0 END) as mattermost_active,
        
        -- Project management tool metrics
        MAX(CASE WHEN METRICS_PATH = 'counts.projects_jira_active' 
            THEN MONTHLY_METRIC_VALUE ELSE 0 END) as jira_active,
        MAX(CASE WHEN METRICS_PATH = 'counts.projects_youtrack_active' 
            THEN MONTHLY_METRIC_VALUE ELSE 0 END) as youtrack_active,
        MAX(CASE WHEN METRICS_PATH = 'counts.projects_asana_active' 
            THEN MONTHLY_METRIC_VALUE ELSE 0 END) as asana_active
            
    FROM mart_ping_instance_metric_monthly
    GROUP BY dim_installation_id

), thresholds AS (

    SELECT 
        dim_installation_id,

        -- Security scanning volume flags
        CASE WHEN (secret_detection_jobs + sast_jobs + 
                container_scanning_jobs + dependency_scanning_jobs) > 500 
            THEN 1 ELSE 0 END as is_critical_security_volume,
        
        CASE WHEN (secret_detection_jobs + sast_jobs + 
                container_scanning_jobs + dependency_scanning_jobs) BETWEEN 100 AND 499
            THEN 1 ELSE 0 END as is_high_security_volume,
        
        -- Security scanner diversity flag
        CASE WHEN (CASE WHEN secret_detection_jobs > 100 THEN 1 ELSE 0 END +
                CASE WHEN sast_jobs > 100 THEN 1 ELSE 0 END +
                CASE WHEN container_scanning_jobs > 100 THEN 1 ELSE 0 END +
                CASE WHEN dependency_scanning_jobs > 100 THEN 1 ELSE 0 END) >= 3
            THEN 1 ELSE 0 END as has_diverse_security_tools,
        
        -- Compliance feature usage flag
        CASE WHEN (CASE WHEN mr_with_approval_rules > 50 THEN 1 ELSE 0 END +
                CASE WHEN protected_branches > 10 THEN 1 ELSE 0 END +
                CASE WHEN sonarqube_active > 0 THEN 1 ELSE 0 END) >= 3
            THEN 1 ELSE 0 END as has_high_compliance_needs,
        
        -- Security review activity flags
        CASE WHEN security_report_views > 200 
            THEN 1 ELSE 0 END as has_critical_security_reviews,
        
        CASE WHEN security_report_views BETWEEN 50 AND 199
            THEN 1 ELSE 0 END as has_high_security_reviews,

        -- Pipeline volume flags
    CASE WHEN internal_pipelines > 5000 OR ci_builds > 25000 
         THEN 1 ELSE 0 END as is_critical_pipeline_volume,
    
    CASE WHEN internal_pipelines > 1000 OR ci_builds > 5000 
         THEN 1 ELSE 0 END as is_high_pipeline_volume,
    
    -- Multi-project complexity flag
    CASE WHEN ci_triggers > 50 AND webhooks > 10 
         THEN 1 ELSE 0 END as is_complex_project_integration,
    
    -- Runner infrastructure flags
    CASE WHEN (project_runners + instance_runners) > 50 
         THEN 1 ELSE 0 END as is_critical_runner_scale,
    
    CASE WHEN (project_runners + instance_runners) > 20 
         THEN 1 ELSE 0 END as is_high_runner_scale,
    
    -- Deployment complexity flag
    CASE WHEN environment_count > 10 
         THEN 1 ELSE 0 END as is_critical_deployment_complexity,
    
    -- Overall complexity score
    CASE WHEN (
        -- Pipeline volume score
        CASE 
            WHEN internal_pipelines > 5000 OR ci_builds > 25000 THEN 3
            WHEN internal_pipelines > 1000 OR ci_builds > 5000 THEN 2
            WHEN internal_pipelines > 500 OR ci_builds > 2500 THEN 1
            ELSE 0 
        END +
        -- Project complexity score
        CASE 
            WHEN ci_triggers > 50 AND webhooks > 10 THEN 2
            WHEN ci_triggers > 20 OR webhooks > 5 THEN 1
            ELSE 0 
        END +
        -- Runner scale score
        CASE 
            WHEN (project_runners + instance_runners) > 50 THEN 3
            WHEN (project_runners + instance_runners) > 20 THEN 2
            WHEN (project_runners + instance_runners) > 10 THEN 1
            ELSE 0 
        END +
        -- Deployment complexity score
        CASE 
            WHEN environment_count > 10 THEN 3
            WHEN environment_count > 5 THEN 2
            WHEN environment_count > 3 THEN 1
            ELSE 0 
        END) >= 8 THEN 1 ELSE 0
    END AS is_critical_complexity,

    -- User activity flags
    CASE WHEN monthly_active_users > 100 OR total_notes > 5000 
         THEN 1 ELSE 0 END as is_critical_user_activity,
    
    CASE WHEN monthly_active_users > 50 OR total_notes > 1000 
         THEN 1 ELSE 0 END as is_high_user_activity,
    
    -- Code review complexity flag
    CASE WHEN open_merge_requests > 50 AND unique_reviewers > 100 
         THEN 1 ELSE 0 END as is_critical_review_complexity,
    
    -- Project scale flags
    CASE WHEN active_projects > 100 
         THEN 1 ELSE 0 END as is_critical_project_scale,
    
    CASE WHEN active_projects > 50 
         THEN 1 ELSE 0 END as is_high_project_scale,
    
    -- Team collaboration flag
    CASE WHEN mr_with_approval_rules > 100 AND unique_reviewers > 50 
         THEN 1 ELSE 0 END as is_complex_collaboration,

    -- Deployment reliability flag
    CASE WHEN total_deployments > 100 
         AND (CASE 
                WHEN total_deployments > 0 
                THEN (failed_deployments * 100.0 / total_deployments)
                ELSE 0 
             END) > 10 
         THEN 1 ELSE 0 END as is_reliability_risk,
    
    -- Complex infrastructure flag
    CASE WHEN environment_count > 5 AND cluster_count > 1
         THEN 1 ELSE 0 END as is_complex_infrastructure,
    
    -- High availability readiness flag
    CASE WHEN prometheus_enabled > 0 
         AND runner_enabled > 0 
         AND active_deployers > 20
         THEN 1 ELSE 0 END as is_ha_ready,
    
    -- Business critical usage flag
    CASE WHEN terraform_states > 0 
         AND k8s_agents > 0 
         AND total_deployments > 100
         THEN 1 ELSE 0 END as is_business_critical,
    
    -- Critical risk combination flag
    CASE WHEN total_deployments > 100 
         AND environment_count > 5 
         AND (CASE 
                WHEN total_deployments > 0 
                THEN (failed_deployments * 100.0 / total_deployments)
                ELSE 0 
             END) > 10
         THEN 1 ELSE 0 END as is_critical_risk,
    
    -- Overall complexity score
    CASE WHEN (
        -- Deployment frequency score
        CASE 
            WHEN total_deployments > 500 THEN 3
            WHEN total_deployments > 100 THEN 2
            WHEN total_deployments > 50 THEN 1
            ELSE 0 
        END +
        -- Environment complexity score
        CASE 
            WHEN environment_count > 10 THEN 3
            WHEN environment_count > 5 THEN 2
            WHEN environment_count > 3 THEN 1
            ELSE 0 
        END +
        -- Infrastructure integration score
        CASE 
            WHEN (prometheus_enabled > 0 AND runner_enabled > 0) THEN 2
            WHEN (prometheus_enabled > 0 OR runner_enabled > 0) THEN 1
            ELSE 0 
        END +
        -- Usage intensity score
        CASE 
            WHEN active_deployers > 50 THEN 3
            WHEN active_deployers > 20 THEN 2
            WHEN active_deployers > 10 THEN 1
            ELSE 0 
        END +
        -- Business critical score
        CASE 
            WHEN (terraform_states > 0 AND k8s_agents > 0) THEN 2
            WHEN (terraform_states > 0 OR k8s_agents > 0) THEN 1
            ELSE 0 
        END) >= 10 THEN 1 ELSE 0
    END AS is_critical_ha_needs,

    -- High integration volume flag
    CASE WHEN webhook_count > 10 
         THEN 1 ELSE 0 END as is_high_integration_volume,
    
    -- CI/CD fragmentation flag
    CASE WHEN (CASE WHEN jenkins_active > 0 THEN 1 ELSE 0 END +
               CASE WHEN bamboo_active > 0 THEN 1 ELSE 0 END +
               CASE WHEN teamcity_active > 0 THEN 1 ELSE 0 END +
               CASE WHEN droneci_active > 0 THEN 1 ELSE 0 END) >= 3
         THEN 1 ELSE 0 END as is_high_cicd_fragmentation,
    
    -- Package diversity flag
    CASE WHEN (CASE WHEN npm_packages > 0 THEN 1 ELSE 0 END +
               CASE WHEN maven_packages > 0 THEN 1 ELSE 0 END +
               CASE WHEN pypi_packages > 0 THEN 1 ELSE 0 END +
               CASE WHEN container_images > 0 THEN 1 ELSE 0 END +
               CASE WHEN helm_charts > 0 THEN 1 ELSE 0 END) >= 3
         THEN 1 ELSE 0 END as is_high_package_diversity,
    
    -- Messaging tool overlap flag
    CASE WHEN (CASE WHEN slack_active > 0 THEN 1 ELSE 0 END +
               CASE WHEN teams_active > 0 THEN 1 ELSE 0 END +
               CASE WHEN discord_active > 0 THEN 1 ELSE 0 END +
               CASE WHEN mattermost_active > 0 THEN 1 ELSE 0 END) >= 3
         THEN 1 ELSE 0 END as is_high_messaging_overlap,
    
    -- Project management tool overlap flag
    CASE WHEN (CASE WHEN jira_active > 0 THEN 1 ELSE 0 END +
               CASE WHEN youtrack_active > 0 THEN 1 ELSE 0 END +
               CASE WHEN asana_active > 0 THEN 1 ELSE 0 END) >= 2
         THEN 1 ELSE 0 END as is_high_pm_overlap,
    
    -- Critical sprawl flag
    CASE WHEN (
        -- Webhook score
        CASE 
            WHEN webhook_count > 20 THEN 3
            WHEN webhook_count > 10 THEN 2
            WHEN webhook_count > 5 THEN 1
            ELSE 0 
        END +
        -- CI/CD sprawl score
        CASE 
            WHEN (CASE WHEN jenkins_active > 0 THEN 1 ELSE 0 END +
                  CASE WHEN bamboo_active > 0 THEN 1 ELSE 0 END +
                  CASE WHEN teamcity_active > 0 THEN 1 ELSE 0 END +
                  CASE WHEN droneci_active > 0 THEN 1 ELSE 0 END) >= 5 THEN 3
            WHEN (CASE WHEN jenkins_active > 0 THEN 1 ELSE 0 END +
                  CASE WHEN bamboo_active > 0 THEN 1 ELSE 0 END +
                  CASE WHEN teamcity_active > 0 THEN 1 ELSE 0 END +
                  CASE WHEN droneci_active > 0 THEN 1 ELSE 0 END) >= 3 THEN 2
            WHEN (CASE WHEN jenkins_active > 0 THEN 1 ELSE 0 END +
                  CASE WHEN bamboo_active > 0 THEN 1 ELSE 0 END +
                  CASE WHEN teamcity_active > 0 THEN 1 ELSE 0 END +
                  CASE WHEN droneci_active > 0 THEN 1 ELSE 0 END) >= 1 THEN 1
            ELSE 0 
        END +
        -- Package diversity score
        CASE 
            WHEN (CASE WHEN npm_packages > 0 THEN 1 ELSE 0 END +
                  CASE WHEN maven_packages > 0 THEN 1 ELSE 0 END +
                  CASE WHEN pypi_packages > 0 THEN 1 ELSE 0 END +
                  CASE WHEN container_images > 0 THEN 1 ELSE 0 END +
                  CASE WHEN helm_charts > 0 THEN 1 ELSE 0 END) >= 5 THEN 3
            WHEN (CASE WHEN npm_packages > 0 THEN 1 ELSE 0 END +
                  CASE WHEN maven_packages > 0 THEN 1 ELSE 0 END +
                  CASE WHEN pypi_packages > 0 THEN 1 ELSE 0 END +
                  CASE WHEN container_images > 0 THEN 1 ELSE 0 END +
                  CASE WHEN helm_charts > 0 THEN 1 ELSE 0 END) >= 3 THEN 2
            WHEN (CASE WHEN npm_packages > 0 THEN 1 ELSE 0 END +
                  CASE WHEN maven_packages > 0 THEN 1 ELSE 0 END +
                  CASE WHEN pypi_packages > 0 THEN 1 ELSE 0 END +
                  CASE WHEN container_images > 0 THEN 1 ELSE 0 END +
                  CASE WHEN helm_charts > 0 THEN 1 ELSE 0 END) >= 1 THEN 1
            ELSE 0 
        END +
        -- Messaging sprawl score
        CASE 
            WHEN (CASE WHEN slack_active > 0 THEN 1 ELSE 0 END +
                  CASE WHEN teams_active > 0 THEN 1 ELSE 0 END +
                  CASE WHEN discord_active > 0 THEN 1 ELSE 0 END +
                  CASE WHEN mattermost_active > 0 THEN 1 ELSE 0 END) >= 5 THEN 3
            WHEN (CASE WHEN slack_active > 0 THEN 1 ELSE 0 END +
                  CASE WHEN teams_active > 0 THEN 1 ELSE 0 END +
                  CASE WHEN discord_active > 0 THEN 1 ELSE 0 END +
                  CASE WHEN mattermost_active > 0 THEN 1 ELSE 0 END) >= 3 THEN 2
            WHEN (CASE WHEN slack_active > 0 THEN 1 ELSE 0 END +
                  CASE WHEN teams_active > 0 THEN 1 ELSE 0 END +
                  CASE WHEN discord_active > 0 THEN 1 ELSE 0 END +
                  CASE WHEN mattermost_active > 0 THEN 1 ELSE 0 END) >= 1 THEN 1
            ELSE 0 
        END +
        -- PM sprawl score
        CASE 
            WHEN (CASE WHEN jira_active > 0 THEN 1 ELSE 0 END +
                  CASE WHEN youtrack_active > 0 THEN 1 ELSE 0 END +
                  CASE WHEN asana_active > 0 THEN 1 ELSE 0 END) >= 3 THEN 3
            WHEN (CASE WHEN jira_active > 0 THEN 1 ELSE 0 END +
                  CASE WHEN youtrack_active > 0 THEN 1 ELSE 0 END +
                  CASE WHEN asana_active > 0 THEN 1 ELSE 0 END) >= 2 THEN 2
            WHEN (CASE WHEN jira_active > 0 THEN 1 ELSE 0 END +
                  CASE WHEN youtrack_active > 0 THEN 1 ELSE 0 END +
                  CASE WHEN asana_active > 0 THEN 1 ELSE 0 END) >= 1 THEN 1
            ELSE 0 
        END) >= 10 THEN 1 ELSE 0 END as is_critical_sprawl,
    
        -- Tool count totals for reference
        (CASE WHEN jenkins_active > 0 THEN 1 ELSE 0 END +
        CASE WHEN bamboo_active > 0 THEN 1 ELSE 0 END +
        CASE WHEN teamcity_active > 0 THEN 1 ELSE 0 END +
        CASE WHEN droneci_active > 0 THEN 1 ELSE 0 END) as active_cicd_tools,
        
        (CASE WHEN npm_packages > 0 THEN 1 ELSE 0 END +
        CASE WHEN maven_packages > 0 THEN 1 ELSE 0 END +
        CASE WHEN pypi_packages > 0 THEN 1 ELSE 0 END +
        CASE WHEN container_images > 0 THEN 1 ELSE 0 END +
        CASE WHEN helm_charts > 0 THEN 1 ELSE 0 END) as package_types_count,
        
        (CASE WHEN slack_active > 0 THEN 1 ELSE 0 END +
        CASE WHEN teams_active > 0 THEN 1 ELSE 0 END +
        CASE WHEN discord_active > 0 THEN 1 ELSE 0 END +
        CASE WHEN mattermost_active > 0 THEN 1 ELSE 0 END) as messaging_integrations,
        
        (CASE WHEN jira_active > 0 THEN 1 ELSE 0 END +
        CASE WHEN youtrack_active > 0 THEN 1 ELSE 0 END +
        CASE WHEN asana_active > 0 THEN 1 ELSE 0 END) AS pm_integrations

    FROM metrics

)

SELECT
    *,
    -- New concatenated description field using standard concatenation
    COALESCE(
        CASE
        WHEN is_critical_security_volume = 1 
        THEN 'This GitLab instance runs over 500 total security jobs, combining secret detection, SAST, container scanning, and dependency scanning. This instance is one of the most security-intensive users. '
        ELSE ''
        END || 
        CASE WHEN is_high_security_volume = 1 
        THEN 'This GitLab instance performs between 100-499 total security jobs, indicating significant but not intensive security scanning activity. '
        ELSE ''
        END ||
        CASE WHEN has_diverse_security_tools = 1 
        THEN 'This GitLab instance uses 3 or more different security scanners extensively (>100 jobs each). This shows the adoption of a comprehensive security approach. '
        ELSE ''
        END ||
        CASE WHEN has_high_compliance_needs = 1 
        THEN 'This GitLab instance heavily utilizes 3 or more compliance features, including having more than 50 merge request approval rules, more than 10 protected branches, and SonarQube integration. '
        ELSE ''
        END ||
        CASE WHEN has_critical_security_reviews = 1 
        THEN 'This GitLab instance has over 200 security report views, indicating very active security review processes. '
        ELSE ''
        END ||
        CASE WHEN has_high_security_reviews = 1 
        THEN 'This GitLab instance allows for 50-199 security report views, indicating regular but less intensive security review activity. '
        ELSE ''
        END ||
        CASE WHEN is_critical_pipeline_volume = 1 
        THEN 'This GitLab instance runs over 5,000 internal pipelines or 25,000 CI builds. This instance has extremely high CI/CD automation needs. '
        ELSE ''
        END ||
        CASE WHEN is_high_pipeline_volume = 1 
        THEN 'This GitLab instance runs over 1,000 internal pipelines or 5,000 CI builds, showing significant but not extreme CI/CD usage. '
        ELSE ''
        END ||
        CASE WHEN is_complex_project_integration = 1 
        THEN 'This GitLab instance uses over 50 CI triggers and 10 webhooks, indicating sophisticated multi-project workflows and external integrations. '
        ELSE ''
        END ||
        CASE WHEN is_critical_runner_scale = 1 
        THEN 'This GitLab instance manages more than 50 total runners (both project-specific and instance-wide), suggesting a large-scale build infrastructure. '
        ELSE ''
        END ||
        CASE WHEN is_high_runner_scale = 1 
        THEN 'This GitLab instance has 20-49 total runners, indicating substantial but not extreme build infrastructure needs. '
        ELSE ''
        END ||
        CASE WHEN is_critical_deployment_complexity = 1 
        THEN 'This GitLab instance manages more than 10 different environments, suggesting complex deployment strategies across multiple stages or applications. '
        ELSE ''
        END ||
        CASE WHEN is_critical_complexity = 1 
        THEN 'This GitLab instance scores high (8+ points) across all complexity metrics, indicating sophisticated CI/CD usage across volume, integration, runners, and deployments. '
        ELSE ''
        END ||
        CASE WHEN is_critical_user_activity = 1 
        THEN 'This GitLab instance has over 100 monthly active users or 5,000+ comments/notes, indicating very high user engagement and collaboration. '
        ELSE ''
        END ||
        CASE WHEN is_high_user_activity = 1 
        THEN 'This GitLab instance has 50 or more monthly active users or 1,000 or more comments/notes, showing significant team activity. '
        ELSE ''
        END ||
        CASE WHEN is_critical_review_complexity = 1 
        THEN 'This GitLab instance manages over 50 open merge requests with 100+ unique reviewers, suggesting a sophisticated code review process. '
        ELSE ''
        END ||
        CASE WHEN is_critical_project_scale = 1 
        THEN 'This GitLab instance manages over 100 active projects, indicating large-scale development operations. '
        ELSE ''
        END ||
        CASE WHEN is_complex_collaboration = 1 
        THEN 'This GitLab instance uses 100+ merge request approval rules with 50+ unique reviewers, indicating formal review processes and structured collaboration. '
        ELSE ''
        END ||
        CASE WHEN is_reliability_risk = 1 
        THEN 'This GitLab instance has a high deployment volume (100+ deployments) but concerning failure rates (>10%), indicating potential stability issues. '
        ELSE ''
        END ||
        CASE WHEN is_complex_infrastructure = 1 
        THEN 'This GitLab instance manages more than 5 environments across multiple clusters, suggesting a sophisticated deployment infrastructure. '
        ELSE ''
        END ||
        CASE WHEN is_ha_ready = 1 
        THEN 'This GitLab instance already uses advanced infrastructure tools (Prometheus and runners) with significant deployer activity (20+ active deployers), showing maturity in deployment practices. '
        ELSE ''
        END ||
        CASE WHEN is_business_critical = 1 
        THEN 'This GitLab instance combines Terraform state management, Kubernetes agents, and high deployment volumes (100+), indicating mission-critical infrastructure. '
        ELSE ''
        END ||
        CASE WHEN is_critical_risk = 1 
        THEN 'This GitLab instance has high-risk characteristics, combining frequent deployments (100+), complex environments (5+), and elevated failure rates (>10%), suggesting an urgent need for improved stability. '
        ELSE ''
        END ||
        CASE WHEN is_critical_ha_needs = 1 
        THEN 'This GitLab instance scores very high (10+ points) across deployment frequency, environment complexity, infrastructure integration, usage intensity, and business-critical features. '
        ELSE ''
        END ||
        CASE WHEN is_high_integration_volume = 1 
        THEN 'This GitLab instance has more than 10 webhooks in use, indicating complex system interconnections and maintenance overhead. '
        ELSE ''
        END ||
        CASE WHEN is_high_cicd_fragmentation = 1 
        THEN 'This GitLab instance supports using 3 or more CI/CD tools simultaneously (e.g., Jenkins, TeamCity, Bamboo), suggesting it can handle parallel pipelines and tool redundancy. '
        ELSE ''
        END ||
        CASE WHEN is_high_package_diversity = 1 
        THEN 'This GitLab instance uses 3+ different package registries (like NPM, Maven, PyPI), indicating a diverse technology stack and multiple storage solutions. '
        ELSE ''
        END ||
        CASE WHEN is_high_messaging_overlap = 1 
        THEN 'This GitLab instance has 3 or more messaging integrations (Slack, Teams, Discord, etc.), indicating fragmentation in communication tools. '
        ELSE ''
        END ||
        CASE WHEN is_high_pm_overlap = 1 
        THEN 'This GitLab instance allows integrating with 2 or more project management tools (Jira, YouTrack, Asana), suggesting scattered project tracking across different platforms. '
        ELSE ''
        END ||
        CASE WHEN is_critical_sprawl = 1 
        THEN 'This GitLab instance scores very high (10+ points) across webhook usage, CI/CD tools, package registries, messaging, and project management tools, indicating severe tool sprawl. '
        ELSE ''
        END,
        'No significant usage patterns detected.'
    ) AS "Product Usage Description"
FROM thresholds
