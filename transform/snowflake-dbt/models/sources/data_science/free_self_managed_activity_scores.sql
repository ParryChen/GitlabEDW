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

), 
-- Base MAU table
base_metrics AS (

    SELECT 
        DIM_INSTALLATION_ID,
        MAX(UMAU_VALUE) as monthly_active_users,
        MAX(host_name) as host_name,

        -------- core dev
        SUM(CASE WHEN METRICS_PATH = 'counts.source_code_pushes' THEN MONTHLY_METRIC_VALUE ELSE 0 END) as push_count,
        SUM(CASE WHEN METRICS_PATH = 'counts.merge_requests' THEN MONTHLY_METRIC_VALUE ELSE 0 END) as mr_count,
        SUM(CASE WHEN METRICS_PATH = 'counts.ci_builds' THEN MONTHLY_METRIC_VALUE ELSE 0 END) as ci_build_count,
        SUM(CASE WHEN METRICS_PATH = 'counts.ci_pipeline_config_repository' THEN MONTHLY_METRIC_VALUE ELSE 0 END) as pipeline_config_count,
        SUM(CASE WHEN METRICS_PATH = 'counts.ci_triggers' THEN MONTHLY_METRIC_VALUE ELSE 0 END) as pipeline_trigger_count,
        -- User metrics
        MAX(CASE WHEN METRICS_PATH = 'redis_hll_counters.source_code.git_write_action_monthly' THEN MONTHLY_METRIC_VALUE ELSE 0 END) as monthly_active_developers,
        MAX(CASE WHEN METRICS_PATH = 'redis_hll_counters.code_review.i_code_review_user_create_mr_monthly' THEN MONTHLY_METRIC_VALUE ELSE 0 END) as monthly_active_mr_creators,
        MAX(CASE WHEN METRICS_PATH = 'redis_hll_counters.ide_edit.g_edit_by_web_ide_monthly' THEN MONTHLY_METRIC_VALUE ELSE 0 END) as monthly_active_web_ide_users,

        ------- devops
        SUM(CASE WHEN METRICS_PATH = 'counts.deployments' THEN MONTHLY_METRIC_VALUE ELSE 0 END) as deployment_count,
        SUM(CASE WHEN METRICS_PATH = 'counts.successful_deployments' THEN MONTHLY_METRIC_VALUE ELSE 0 END) as successful_deployment_count,
        SUM(CASE WHEN METRICS_PATH = 'counts.failed_deployments' THEN MONTHLY_METRIC_VALUE ELSE 0 END) as failed_deployment_count,
        SUM(CASE WHEN METRICS_PATH = 'counts.kubernetes_agent_k8s_api_proxy_request' THEN MONTHLY_METRIC_VALUE ELSE 0 END) as k8s_request_count,
        SUM(CASE WHEN METRICS_PATH = 'counts.releases' THEN MONTHLY_METRIC_VALUE ELSE 0 END) as release_count,
        SUM(CASE WHEN METRICS_PATH = 'counts.environments' THEN MONTHLY_METRIC_VALUE ELSE 0 END) as environment_count,
        -- User metrics
        MAX(CASE WHEN METRICS_PATH = 'redis_hll_counters.ci_users.ci_users_executing_deployment_job_monthly' THEN MONTHLY_METRIC_VALUE ELSE 0 END) as monthly_active_deployers,
        MAX(CASE WHEN METRICS_PATH = 'redis_hll_counters.environments.users_visiting_environments_pages_monthly' THEN MONTHLY_METRIC_VALUE ELSE 0 END) as monthly_active_environment_users,

        ------- Security & Compliance
        SUM(CASE WHEN METRICS_PATH = 'counts.sast_jobs' THEN MONTHLY_METRIC_VALUE ELSE 0 END) as sast_scan_count,
        SUM(CASE WHEN METRICS_PATH = 'counts.dast_jobs' THEN MONTHLY_METRIC_VALUE ELSE 0 END) as dast_scan_count,
        SUM(CASE WHEN METRICS_PATH = 'counts.container_scanning_jobs' THEN MONTHLY_METRIC_VALUE ELSE 0 END) as container_scan_count,
        SUM(CASE WHEN METRICS_PATH = 'counts.dependency_scanning_jobs' THEN MONTHLY_METRIC_VALUE ELSE 0 END) as dependency_scan_count,
        SUM(CASE WHEN METRICS_PATH = 'counts.secret_detection_jobs' THEN MONTHLY_METRIC_VALUE ELSE 0 END) as secret_scan_count,
        SUM(CASE WHEN METRICS_PATH = 'counts.license_management_jobs' THEN MONTHLY_METRIC_VALUE ELSE 0 END) as license_scan_count,
        SUM(CASE WHEN METRICS_PATH = 'counts_monthly.code_quality_jobs' THEN MONTHLY_METRIC_VALUE ELSE 0 END) as code_quality_scan_count,
        -- User metrics
        MAX(CASE WHEN METRICS_PATH = 'redis_hll_counters.secure.user_sast_jobs' THEN MONTHLY_METRIC_VALUE ELSE 0 END) as monthly_active_sast_users,
        MAX(CASE WHEN METRICS_PATH = 'redis_hll_counters.secure.user_dast_jobs' THEN MONTHLY_METRIC_VALUE ELSE 0 END) as monthly_active_dast_users,
        MAX(CASE WHEN METRICS_PATH = 'redis_hll_counters.secure.user_dependency_scanning_jobs' THEN MONTHLY_METRIC_VALUE ELSE 0 END) as monthly_active_dependency_scan_users,
        MAX(CASE WHEN METRICS_PATH = 'redis_hll_counters.secure.user_container_scanning_jobs' THEN MONTHLY_METRIC_VALUE ELSE 0 END) as monthly_active_container_scan_users,
        MAX(CASE WHEN METRICS_PATH = 'redis_hll_counters.secure.user_secret_detection_jobs' THEN MONTHLY_METRIC_VALUE ELSE 0 END) as monthly_active_secret_scan_users,


        ------- Collaboration & Planning
        SUM(CASE WHEN METRICS_PATH = 'counts.issues' THEN MONTHLY_METRIC_VALUE ELSE 0 END) as issue_count,
        SUM(CASE WHEN METRICS_PATH = 'counts.notes' THEN MONTHLY_METRIC_VALUE ELSE 0 END) as comment_count,
        SUM(CASE WHEN METRICS_PATH = 'counts.projects' THEN MONTHLY_METRIC_VALUE ELSE 0 END) as project_count,
        SUM(CASE WHEN METRICS_PATH = 'counts.boards' THEN MONTHLY_METRIC_VALUE ELSE 0 END) as board_count,
        SUM(CASE WHEN METRICS_PATH = 'counts.epics' THEN MONTHLY_METRIC_VALUE ELSE 0 END) as epic_count,
        SUM(CASE WHEN METRICS_PATH = 'counts.milestones' THEN MONTHLY_METRIC_VALUE ELSE 0 END) as milestone_count,
        -- User metrics
        MAX(CASE WHEN METRICS_PATH = 'redis_hll_counters.issues_edit.g_project_management_issue_created_monthly' THEN MONTHLY_METRIC_VALUE ELSE 0 END) as monthly_active_issue_creators,
        MAX(CASE WHEN METRICS_PATH = 'redis_hll_counters.code_review.i_code_review_user_review_requested_monthly' THEN MONTHLY_METRIC_VALUE ELSE 0 END) as monthly_active_reviewers,
        MAX(CASE WHEN METRICS_PATH = 'counts_monthly.aggregated_metrics.code_review_category_monthly_active_users' THEN MONTHLY_METRIC_VALUE ELSE 0 END) as monthly_code_review_users,

        ------- Core dev metrics
        CASE 
            WHEN monthly_active_developers > 0 THEN mr_count / monthly_active_developers 
            ELSE 0 
        END as mrs_per_dev,
        CASE 
            WHEN monthly_active_developers > 0 THEN ci_build_count / monthly_active_developers 
            ELSE 0 
        END as builds_per_dev,
        CASE 
            WHEN monthly_active_developers > 0 THEN pipeline_config_count / monthly_active_developers 
            ELSE 0 
        END as pipelines_per_dev,

        ------- DevOps Metrics
        CASE 
            WHEN monthly_active_developers > 0 THEN successful_deployment_count::FLOAT / monthly_active_developers 
            ELSE 0 
        END as deployments_per_dev,
        CASE 
            WHEN monthly_active_developers > 0 THEN environment_count::FLOAT / monthly_active_developers 
            ELSE 0 
        END as envs_per_dev,
        CASE 
            WHEN monthly_active_developers > 0 THEN release_count::FLOAT / monthly_active_developers 
            ELSE 0 
        END as releases_per_dev,
        CASE 
            WHEN k8s_request_count > 0 THEN 100
            ELSE 0 
        END as k8s_usage,

        ------- Collaboration & Planning Metrics
        CASE 
            WHEN monthly_active_developers > 0 THEN monthly_active_reviewers::FLOAT / monthly_active_developers 
            ELSE 0 
        END as review_rate,
        CASE 
            WHEN mr_count > 0 THEN comment_count::FLOAT / mr_count 
            ELSE 0 
        END as comments_per_mr,
        CASE 
            WHEN monthly_active_developers > 0 THEN issue_count::FLOAT / monthly_active_developers 
            ELSE 0 
        END as issues_per_dev,
        CASE 
            WHEN project_count > 0 THEN board_count::FLOAT / project_count 
            ELSE 0 
        END as board_usage,

        ------- Security & Compliance Metrics
        COALESCE(sast_scan_count, 0) + 
        COALESCE(dast_scan_count, 0) + 
        COALESCE(container_scan_count, 0) + 
        COALESCE(dependency_scan_count, 0) + 
        COALESCE(secret_scan_count, 0) + 
        COALESCE(license_scan_count, 0) as total_scans,
        CASE 
            WHEN mr_count > 0 THEN 
                (COALESCE(sast_scan_count, 0) + COALESCE(dast_scan_count, 0) + 
                 COALESCE(container_scan_count, 0) + COALESCE(dependency_scan_count, 0) + 
                 COALESCE(secret_scan_count, 0) + COALESCE(license_scan_count, 0)) / mr_count
            ELSE 0 
        END as scans_per_mr,
        (CASE WHEN COALESCE(sast_scan_count, 0) > 0 THEN 1 ELSE 0 END +
         CASE WHEN COALESCE(dast_scan_count, 0) > 0 THEN 1 ELSE 0 END +
         CASE WHEN COALESCE(container_scan_count, 0) > 0 THEN 1 ELSE 0 END +
         CASE WHEN COALESCE(dependency_scan_count, 0) > 0 THEN 1 ELSE 0 END +
         CASE WHEN COALESCE(secret_scan_count, 0) > 0 THEN 1 ELSE 0 END +
         CASE WHEN COALESCE(license_scan_count, 0) > 0 THEN 1 ELSE 0 END)::FLOAT as security_feature_adoption,
        GREATEST(
            COALESCE(monthly_active_sast_users, 0),
            COALESCE(monthly_active_dast_users, 0),
            COALESCE(monthly_active_dependency_scan_users, 0),
            COALESCE(monthly_active_container_scan_users, 0),
            COALESCE(monthly_active_secret_scan_users, 0)
        ) as security_users

    FROM mart_ping_instance_metric_monthly
    GROUP BY DIM_INSTALLATION_ID

), 

scores AS (
    SELECT 
        *,
        --- Core Dev scores
        CASE 
            WHEN mrs_per_dev = 0 THEN 0
            ELSE PERCENT_RANK() OVER (ORDER BY mrs_per_dev) * 100 
        END * 0.4 as mr_score,
        CASE 
            WHEN builds_per_dev = 0 THEN 0
            ELSE PERCENT_RANK() OVER (ORDER BY builds_per_dev) * 100 
        END * 0.3 as build_score,
        CASE 
            WHEN pipelines_per_dev = 0 THEN 0
            ELSE PERCENT_RANK() OVER (ORDER BY pipelines_per_dev) * 100 
        END * 0.2 as pipeline_score,
        CASE 
            WHEN monthly_active_web_ide_users = 0 THEN 0
            ELSE PERCENT_RANK() OVER (ORDER BY monthly_active_web_ide_users) * 100 
        END * 0.1 as ide_score,

        --- DevOps scores
        CASE 
            WHEN deployments_per_dev = 0 THEN 0
            ELSE PERCENT_RANK() OVER (ORDER BY deployments_per_dev) * 100 
        END * 0.4 as deployment_score,
        CASE 
            WHEN envs_per_dev = 0 THEN 0
            ELSE PERCENT_RANK() OVER (ORDER BY envs_per_dev) * 100 
        END * 0.3 as env_score,
        CASE 
            WHEN releases_per_dev = 0 THEN 0
            ELSE PERCENT_RANK() OVER (ORDER BY releases_per_dev) * 100 
        END * 0.2 as release_score,
        k8s_usage * 0.1 as k8s_score,

        --- Collaboration & Planning scores
        CASE 
            WHEN review_rate = 0 THEN 0
            ELSE PERCENT_RANK() OVER (ORDER BY review_rate) * 100 
        END * 0.4 as review_score,
        CASE 
            WHEN comments_per_mr = 0 THEN 0
            ELSE PERCENT_RANK() OVER (ORDER BY comments_per_mr) * 100 
        END * 0.3 as comment_score,
        CASE 
            WHEN issues_per_dev = 0 THEN 0
            ELSE PERCENT_RANK() OVER (ORDER BY issues_per_dev) * 100 
        END * 0.2 as issue_score,
        CASE 
            WHEN board_usage = 0 THEN 0
            ELSE PERCENT_RANK() OVER (ORDER BY board_usage) * 100 
        END * 0.1 as board_score,

        --- Security & Compliance scores
        CASE 
            WHEN scans_per_mr = 0 THEN 0
            ELSE PERCENT_RANK() OVER (ORDER BY scans_per_mr) * 100 
        END * 0.4 as scan_score,
        CASE 
            WHEN code_quality_scan_count = 0 THEN 0
            ELSE PERCENT_RANK() OVER (ORDER BY code_quality_scan_count) * 100 
        END * 0.3 as quality_score,
        CASE 
            WHEN security_feature_adoption = 0 THEN 0
            ELSE PERCENT_RANK() OVER (ORDER BY security_feature_adoption) * 100 
        END * 0.2 as feature_score,
        CASE 
            WHEN security_users = 0 THEN 0
            ELSE PERCENT_RANK() OVER (ORDER BY security_users) * 100 
        END * 0.1 as security_participation_score,

        --- Overall score
        (mr_score + build_score + pipeline_score + ide_score) as core_score,
        (deployment_score + env_score + release_score + k8s_score) as devops_score,
        (review_score + comment_score + issue_score + board_score) as collab_score,
        (scan_score + quality_score + feature_score + security_participation_score) as security_score,

        --- Weighted scores
        (core_score * 0.35 + 
         devops_score * 0.25 + 
         collab_score * 0.25 + 
         security_score * 0.15) as total_score
        
    FROM base_metrics
), percentiles AS (

    SELECT 
        *,
        PERCENTILE_CONT(0.20) WITHIN GROUP (ORDER BY 
            (core_score * 0.35 + devops_score * 0.25 + 
             collab_score * 0.25 + security_score * 0.15)) OVER () as p20,
        PERCENTILE_CONT(0.55) WITHIN GROUP (ORDER BY 
            (core_score * 0.35 + devops_score * 0.25 + 
             collab_score * 0.25 + security_score * 0.15)) OVER () as p55,
        PERCENTILE_CONT(0.80) WITHIN GROUP (ORDER BY 
            (core_score * 0.35 + devops_score * 0.25 + 
             collab_score * 0.25 + security_score * 0.15)) OVER () as p80,
        PERCENTILE_CONT(0.95) WITHIN GROUP (ORDER BY 
            (core_score * 0.35 + devops_score * 0.25 + 
             collab_score * 0.25 + security_score * 0.15)) OVER () as p95,

        --- Final scores
        CASE 
            WHEN total_score <= p20 THEN 'Minimal'
            WHEN total_score <= p55 THEN 'Light'
            WHEN total_score <= p80 THEN 'Moderate'
            WHEN total_score <= p95 THEN 'Active'
            WHEN total_score > p95 THEN 'Power'
        END as maturity_level
    FROM scores
)

SELECT *
FROM percentiles
