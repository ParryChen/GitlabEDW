WITH dim_namespace AS (

  SELECT * FROM {{ ref('dim_namespace') }}

),

mart_product_usage_free_user_metrics_monthly AS (

  SELECT * FROM {{ ref('mart_product_usage_free_user_metrics_monthly') }}

),

gitlab_dotcom_users_xf AS (

  SELECT * FROM {{ ref('gitlab_dotcom_users_xf') }}

),

dim_marketing_contact_no_pii AS (

  SELECT * FROM {{ ref('dim_marketing_contact_no_pii') }}

),

mart_crm_account AS (

  SELECT * FROM {{ ref('mart_crm_account') }}
),

gitlab_dotcom_gitlab_subscriptions_snapshots AS (

  SELECT * FROM {{ ref('gitlab_dotcom_gitlab_subscriptions_snapshots_base') }}

),

active_namespaces AS (

  SELECT
    -- Base namespace information
    n.dim_namespace_id,
    n.namespace_name,
    n.created_at,
    n.creator_id,
    users.user_name                             AS creator_name,
    users.email                                 AS creator_email,
    SPLIT_PART(users.email, '@', 2)             AS domain,
    mc.dim_crm_account_id,
    a.crm_account_name,
    u.umau_28_days_user                         AS monthly_active_users,

    -- Additional Time-Based Raw Metrics
    DATEDIFF('day', n.created_at, CURRENT_DATE) AS namespace_age_days,

    -- 1. Core Development Workflow Metrics
    u.ci_builds_28_days_user,
    u.ci_pipelines_28_days_user,
    u.ci_pipeline_config_repository_28_days_user,
    u.commit_ci_config_file_28_days_user,
    u.source_code_pushes_all_time_event,
    u.web_ide_edit_28_days_user,

    -- 2. Collaboration Metrics
    u.code_review_user_approve_mr_28_days_user,
    u.protected_branches_28_days_user,
    u.merge_requests_with_required_code_owners_28_days_user,

    -- 3. Project Management Metrics
    u.project_management_issue_milestone_changed_28_days_user,
    u.project_management_issue_iteration_changed_28_days_user,
    u.issues_edit_28_days_user,
    u.service_desk_issues_28_days_user,

    -- 4. DevOps Practice Metrics
    u.auto_devops_pipelines_28_days_user,
    u.successful_deployments_28_days_user,
    u.failed_deployments_28_days_user,
    u.deployments_28_days_event,
    u.analytics_value_stream_28_days_event,
    u.ci_internal_pipelines_all_time_event,
    u.ci_external_pipelines_all_time_event,

    -- 5. Advanced Feature Usage
    u.packages_28_days_event,
    u.releases_28_days_user,
    u.feature_flags_all_time_event,
    u.analytics_28_days_user,

    -- 6. Security Practice Metrics
    u.user_sast_jobs_28_days_user,
    u.user_secret_detection_jobs_28_days_user,
    u.user_dependency_scanning_jobs_28_days_user,
    u.user_unique_users_all_secure_scanners_28_days_user,

    -- 7. Infrastructure Metrics
    u.project_clusters_enabled_28_days_user,
    u.active_project_runners_all_time_event,
    u.terraform_state_api_28_days_user,
    u.gitaly_servers_all_time_event

  FROM dim_namespace AS n
  INNER JOIN mart_product_usage_free_user_metrics_monthly AS u
    ON n.dim_namespace_id = u.dim_namespace_id
  LEFT JOIN gitlab_dotcom_users_xf AS users
    ON n.creator_id = users.user_id
  LEFT JOIN dim_marketing_contact_no_pii AS mc
    ON users.user_id = mc.gitlab_dotcom_user_id
  LEFT JOIN mart_crm_account AS a
    ON mc.dim_crm_account_id = a.dim_crm_account_id
  LEFT JOIN gitlab_dotcom_gitlab_subscriptions_snapshots AS subs
    ON n.dim_namespace_id = subs.namespace_id
      AND subs.valid_to IS NULL  -- Get current subscription record
  WHERE u.reporting_month = DATE_TRUNC('MONTH', DATEADD(MONTH, -1, CURRENT_DATE))
    AND n.is_setup_for_company = TRUE
    AND n.namespace_type = 'Group'
    AND u.delivery_type = 'SaaS'
    AND mc.dim_crm_account_id IS NOT NULL
    AND u.umau_28_days_user > 0

    AND (
      subs.namespace_id IS NULL  -- No subscription record
      OR subs.gitlab_subscription_end_date < CURRENT_DATE  -- Expired subscription
    )  

    AND creator_email NOT LIKE '%@gmail.%'     -- Covers gmail.com
    AND creator_email NOT LIKE '%@yahoo.%'     -- Covers yahoo.com, yahoo.fr, yahoo.co.uk, yahoo.co.jp, yahoo.co.in, yahoo.com.br, yahoo.de, yahoo.es, yahoo.ca, yahoo.it, etc.
    AND creator_email NOT LIKE '%@outlook.%'   -- Covers outlook.com, outlook.fr, outlook.de, outlook.co.id, outlook.es, outlook.jp, outlook.it, etc.
    AND creator_email NOT LIKE '%@hotmail.%'   -- Covers hotmail.com, hotmail.fr, hotmail.co.uk, hotmail.it, hotmail.de, hotmail.es, etc.
    AND creator_email NOT LIKE '%@live.%'      -- Covers live.com, live.fr, live.co.uk, live.nl, live.de, live.it, live.ca, etc.
    AND creator_email NOT LIKE '%@icloud.%'    -- Covers icloud.com
    AND creator_email NOT LIKE '%@mail.%'      -- Covers mail.ru, mail.com, mail.de, mail.bg, mail.ee
    AND creator_email NOT LIKE '%@msn.%'       -- Covers msn.com, msn.cn
    AND creator_email NOT LIKE '%@windowslive.%' -- Covers windowslive.com

    AND creator_email NOT LIKE '%@protonmail.%' -- Covers protonmail.com
    AND creator_email NOT LIKE '%@proton.%'    -- Covers proton.me
    AND creator_email NOT LIKE '%@fastmail.%'  -- Covers fastmail.com, fastmail.fm, fastmail.net
    AND creator_email NOT LIKE '%@hushmail.%'  -- Covers hushmail.com
    AND creator_email NOT LIKE '%@zoho.%'      -- Covers zoho.com
    AND creator_email NOT LIKE '%@runbox.%'    -- Covers runbox.com

    AND creator_email NOT LIKE '%@qq.%'        -- Covers qq.com, vip.qq.com
    AND creator_email NOT LIKE '%@163.%'       -- Covers 163.com
    AND creator_email NOT LIKE '%@126.%'       -- Covers 126.com
    AND creator_email NOT LIKE '%@sina.%'      -- Covers sina.com, sina.cn
    AND creator_email NOT LIKE '%@naver.%'     -- Covers naver.com
    AND creator_email NOT LIKE '%@hanmail.%'   -- Covers hanmail.net
    AND creator_email NOT LIKE '%@yeah.%'      -- Covers yeah.net
    AND creator_email NOT LIKE '%@aliyun.%'    -- Covers aliyun.com
    AND creator_email NOT LIKE '%@sohu.%'      -- Covers sohu.com

    AND creator_email NOT LIKE '%@web.%'       -- Covers web.de
    AND creator_email NOT LIKE '%@gmx.%'       -- Covers gmx.de, gmx.net, gmx.com, gmx.at, gmx.li
    AND creator_email NOT LIKE '%@t-online.%'  -- Covers t-online.de
    AND creator_email NOT LIKE '%@freenet.%'   -- Covers freenet.de
    AND creator_email NOT LIKE '%@orange.%'    -- Covers orange.fr
    AND creator_email NOT LIKE '%@libero.%'    -- Covers libero.it
    AND creator_email NOT LIKE '%@tiscali.%'   -- Covers tiscali.it, tiscali.co.uk
    AND creator_email NOT LIKE '%@laposte.%'   -- Covers laposte.net
    AND creator_email NOT LIKE '%@seznam.%'    -- Covers seznam.cz
    AND creator_email NOT LIKE '%@wp.%'        -- Covers wp.pl
    AND creator_email NOT LIKE '%@onet.%'      -- Covers onet.pl, onet.eu

    AND creator_email NOT LIKE '%@comcast.%'   -- Covers comcast.net, comcast.com
    AND creator_email NOT LIKE '%@verizon.%'   -- Covers verizon.net
    AND creator_email NOT LIKE '%@att.%'       -- Covers att.net
    AND creator_email NOT LIKE '%@cox.%'       -- Covers cox.com, cox.net
    AND creator_email NOT LIKE '%@shaw.%'      -- Covers shaw.ca
    AND creator_email NOT LIKE '%@rogers.%'    -- Covers rogers.com
    AND creator_email NOT LIKE '%@telenet.%'   -- Covers telenet.be
    AND creator_email NOT LIKE '%@bigpond.%'   -- Covers bigpond.com, bigpond.net.au
    AND creator_email NOT LIKE '%@telstra.%'   -- Covers telstra.com.au, telstra.com
    AND creator_email NOT LIKE '%@virginmedia.%' -- Covers virginmedia.com
    AND creator_email NOT LIKE '%@sbcglobal.%' -- Covers sbcglobal.net
    AND creator_email NOT LIKE '%@bellsouth.%' -- Covers bellsouth.net

    AND creator_email NOT LIKE '%@yopmail.%'   -- Covers yopmail.com
    AND creator_email NOT LIKE '%@mailinator.%' -- Covers mailinator.com
    AND creator_email NOT LIKE '%@sharklasers.%' -- Covers sharklasers.com
    AND creator_email NOT LIKE '%@trash-mail.%' -- Covers trash-mail.com
    AND creator_email NOT LIKE '%@getnada.%'   -- Covers getnada.com
    AND creator_email NOT LIKE '%@maildrop.%'  -- Covers maildrop.cc

    AND creator_email NOT LIKE '%@aol.%'       -- Covers aol.com
    AND creator_email NOT LIKE '%@mac.%'       -- Covers mac.com
    AND creator_email NOT LIKE '%@me.%'        -- Covers me.com
    AND creator_email NOT LIKE '%@googlcreator_email.%' -- Covers googlcreator_email.com
    AND creator_email NOT LIKE '%@rediffmail.%' -- Covers rediffmail.com
    AND creator_email NOT LIKE '%@ymail.%'     -- Covers ymail.com
    AND creator_email NOT LIKE '%@rocketmail.%' -- Covers rocketmail.com

    AND creator_email NOT LIKE '%@test.%'      -- Covers test.com
    AND creator_email NOT LIKE '%@asdf.%'      -- Covers asdf.com
    AND creator_email NOT LIKE '%@abc.%'       -- Covers abc.com
    AND creator_email NOT LIKE '%@usa.%'       -- Covers usa.com, usa.net
    AND creator_email NOT LIKE '%@engineer.%'   -- Covers engineer.com
    AND creator_email NOT LIKE '%@consultant.%' -- Covers consultant.com

)

SELECT
  -- Original fields from the CTE
  *,

  -- Core Development Score Components (40 pts max)
  CASE WHEN ci_pipelines_28_days_user > 0 THEN 10 ELSE 0 END                          AS ci_pipeline_score,
  CASE
    WHEN ci_builds_28_days_user > 10 THEN 10
    WHEN ci_builds_28_days_user > 0 THEN 5
    ELSE 0
  END                                                                                 AS ci_builds_score,
  CASE
    WHEN deployments_28_days_event > 50 THEN 20
    WHEN deployments_28_days_event > 10 THEN 15
    WHEN deployments_28_days_event > 0 THEN 10
    ELSE 0
  END                                                                                 AS deployment_score,

  -- Collaboration Score Components (30 pts max)
  CASE WHEN code_review_user_approve_mr_28_days_user > 0 THEN 10 ELSE 0 END           AS code_review_score,
  CASE WHEN protected_branches_28_days_user > 0 THEN 10 ELSE 0 END                    AS protected_branches_score,
  CASE WHEN issues_edit_28_days_user > 0 THEN 10 ELSE 0 END                           AS issue_tracking_score,

  -- Advanced Features Score Components (30 pts max)
  CASE WHEN user_unique_users_all_secure_scanners_28_days_user > 0 THEN 10 ELSE 0 END AS security_score,
  CASE WHEN analytics_28_days_user > 0 THEN 10 ELSE 0 END                             AS analytics_score,
  CASE WHEN feature_flags_all_time_event > 0 THEN 10 ELSE 0 END                       AS feature_flags_score,

  -- Category Subtotals
  LEAST(
    40,
    CASE WHEN ci_pipelines_28_days_user > 0 THEN 10 ELSE 0 END
    + CASE WHEN ci_builds_28_days_user > 10 THEN 10
      WHEN ci_builds_28_days_user > 0 THEN 5
      ELSE 0
    END
    + CASE WHEN deployments_28_days_event > 50 THEN 20
      WHEN deployments_28_days_event > 10 THEN 15
      WHEN deployments_28_days_event > 0 THEN 10
      ELSE 0
    END
  )                                                                                   AS core_development_score,

  LEAST(
    30,
    CASE WHEN code_review_user_approve_mr_28_days_user > 0 THEN 10 ELSE 0 END
    + CASE WHEN protected_branches_28_days_user > 0 THEN 10 ELSE 0 END
    + CASE WHEN issues_edit_28_days_user > 0 THEN 10 ELSE 0 END
  )                                                                                   AS collaboration_score,

  LEAST(
    30,
    CASE WHEN user_unique_users_all_secure_scanners_28_days_user > 0 THEN 10 ELSE 0 END
    + CASE WHEN analytics_28_days_user > 0 THEN 10 ELSE 0 END
    + CASE WHEN feature_flags_all_time_event > 0 THEN 10 ELSE 0 END
  )                                                                                   AS advanced_features_score,

  -- Total Activity Score
  LEAST(
    40,
    CASE WHEN ci_pipelines_28_days_user > 0 THEN 10 ELSE 0 END
    + CASE WHEN ci_builds_28_days_user > 10 THEN 10
      WHEN ci_builds_28_days_user > 0 THEN 5
      ELSE 0
    END
    + CASE WHEN deployments_28_days_event > 50 THEN 20
      WHEN deployments_28_days_event > 10 THEN 15
      WHEN deployments_28_days_event > 0 THEN 10
      ELSE 0
    END
  )
  + LEAST(
    30,
    CASE WHEN code_review_user_approve_mr_28_days_user > 0 THEN 10 ELSE 0 END
    + CASE WHEN protected_branches_28_days_user > 0 THEN 10 ELSE 0 END
    + CASE WHEN issues_edit_28_days_user > 0 THEN 10 ELSE 0 END
  )
  + LEAST(
    30,
    CASE WHEN user_unique_users_all_secure_scanners_28_days_user > 0 THEN 10 ELSE 0 END
    + CASE WHEN analytics_28_days_user > 0 THEN 10 ELSE 0 END
    + CASE WHEN feature_flags_all_time_event > 0 THEN 10 ELSE 0 END
  )                                                                                   AS total_activity_score,

  -- Activity Level
  CASE
    WHEN (
      LEAST(
        40,
        CASE WHEN ci_pipelines_28_days_user > 0 THEN 10 ELSE 0 END
        + CASE WHEN ci_builds_28_days_user > 10 THEN 10
          WHEN ci_builds_28_days_user > 0 THEN 5
          ELSE 0
        END
        + CASE WHEN deployments_28_days_event > 50 THEN 20
          WHEN deployments_28_days_event > 10 THEN 15
          WHEN deployments_28_days_event > 0 THEN 10
          ELSE 0
        END
      )
      + LEAST(
        30,
        CASE WHEN code_review_user_approve_mr_28_days_user > 0 THEN 10 ELSE 0 END
        + CASE WHEN protected_branches_28_days_user > 0 THEN 10 ELSE 0 END
        + CASE WHEN issues_edit_28_days_user > 0 THEN 10 ELSE 0 END
      )
      + LEAST(
        30,
        CASE WHEN user_unique_users_all_secure_scanners_28_days_user > 0 THEN 10 ELSE 0 END
        + CASE WHEN analytics_28_days_user > 0 THEN 10 ELSE 0 END
        + CASE WHEN feature_flags_all_time_event > 0 THEN 10 ELSE 0 END
      )
    ) >= 40 THEN 'High Activity'
    WHEN (
      LEAST(
        40,
        CASE WHEN ci_pipelines_28_days_user > 0 THEN 10 ELSE 0 END
        + CASE WHEN ci_builds_28_days_user > 10 THEN 10
          WHEN ci_builds_28_days_user > 0 THEN 5
          ELSE 0
        END
        + CASE WHEN deployments_28_days_event > 50 THEN 20
          WHEN deployments_28_days_event > 10 THEN 15
          WHEN deployments_28_days_event > 0 THEN 10
          ELSE 0
        END
      )
      + LEAST(
        30,
        CASE WHEN code_review_user_approve_mr_28_days_user > 0 THEN 10 ELSE 0 END
        + CASE WHEN protected_branches_28_days_user > 0 THEN 10 ELSE 0 END
        + CASE WHEN issues_edit_28_days_user > 0 THEN 10 ELSE 0 END
      )
      + LEAST(
        30,
        CASE WHEN user_unique_users_all_secure_scanners_28_days_user > 0 THEN 10 ELSE 0 END
        + CASE WHEN analytics_28_days_user > 0 THEN 10 ELSE 0 END
        + CASE WHEN feature_flags_all_time_event > 0 THEN 10 ELSE 0 END
      )
    ) >= 15 THEN 'Medium Activity'
    ELSE 'Low Activity'
  END                                                                                 AS activity_level,

  COALESCE(
    -- Core Development Usage
    CASE
      WHEN core_development_score >= 30
        THEN 'This namespace demonstrates intensive development activity with extensive CI/CD usage and deployment practices. '
      WHEN core_development_score >= 15
        THEN 'This namespace shows moderate development activity with regular CI/CD pipeline usage. '
      WHEN core_development_score > 0
        THEN 'This namespace has basic development activity with minimal CI/CD usage. '
      ELSE ''
    END

    -- Deployment Volume
    || CASE
      WHEN deployments_28_days_event > 50
        THEN 'They are running a high-volume deployment environment with over 50 deployments per month, indicating mature DevOps practices. '
      WHEN deployments_28_days_event > 10
        THEN 'They maintain regular deployment activity with 10-50 deployments monthly, showing growing DevOps maturity. '
      WHEN deployments_28_days_event > 0
        THEN 'They have started implementing deployment practices with occasional deployments. '
      ELSE ''
    END

    -- Collaboration Patterns
    || CASE
      WHEN collaboration_score >= 20
        THEN 'The team shows strong collaboration practices, actively using code reviews, protected branches, and issue tracking. '
      WHEN collaboration_score >= 10
        THEN 'There is moderate team collaboration with some usage of GitLab''s collaboration features. '
      WHEN collaboration_score > 0
        THEN 'The team is beginning to adopt collaboration features. '
      ELSE ''
    END

    -- User Activity Scale
    || CASE
      WHEN monthly_active_users > 10
        THEN 'This is a sizeable team with over 10 active users engaging with the platform monthly. '
      WHEN monthly_active_users > 5
        THEN 'This is a medium-sized team with 5-10 active users. '
      ELSE 'This is a small team with less than 5 active users. '
    END

    -- Advanced Features - Security
    || CASE
      WHEN user_sast_jobs_28_days_user > 0
        THEN 'The team has implemented SAST scanning for code security. '
      ELSE ''
    END

    || CASE
      WHEN user_secret_detection_jobs_28_days_user > 0
        THEN 'They are actively using secret detection to prevent credential exposure. '
      ELSE ''
    END

    || CASE
      WHEN user_dependency_scanning_jobs_28_days_user > 0
        THEN 'Dependency scanning is in place to monitor third-party vulnerabilities. '
      ELSE ''
    END

    -- Advanced Features - Analytics & Planning
    || CASE
      WHEN analytics_28_days_user > 0
        THEN 'The team utilizes GitLab analytics for project insights. '
      ELSE ''
    END

    || CASE
      WHEN analytics_value_stream_28_days_event > 0
        THEN 'They are leveraging value stream analytics to optimize their development workflow. '
      ELSE ''
    END

    -- Advanced Features - Infrastructure
    || CASE
      WHEN project_clusters_enabled_28_days_user > 0
        THEN 'They have configured Kubernetes clusters for deployment infrastructure. '
      ELSE ''
    END

    || CASE
      WHEN terraform_state_api_28_days_user > 0
        THEN 'The team is managing infrastructure as code using Terraform integration. '
      ELSE ''
    END

    -- Advanced Features - Release Management
    || CASE
      WHEN feature_flags_all_time_event > 0
        THEN 'Feature flags are being used for controlled feature rollouts. '
      ELSE ''
    END

    || CASE
      WHEN packages_28_days_event > 0
        THEN 'They are utilizing GitLab package registry for artifact management. '
      ELSE ''
    END

    || CASE
      WHEN releases_28_days_user > 0
        THEN 'The team is managing releases through GitLab''s release features. '
      ELSE ''
    END

    -- Activity Level Summary
    || CASE
      WHEN activity_level = 'High Activity'
        THEN 'Overall, this is a highly active namespace that would benefit from additional Enterprise features and support.'
      WHEN activity_level = 'Medium Activity'
        THEN 'Overall, this namespace shows promising activity levels and could benefit from additional GitLab features.'
      ELSE 'Overall, this namespace has opportunity for increased GitLab adoption and usage.'
    END,
    'Limited usage data available for this namespace.'
  )                                                                                   AS "Usage Summary"

FROM active_namespaces
ORDER BY total_activity_score DESC
