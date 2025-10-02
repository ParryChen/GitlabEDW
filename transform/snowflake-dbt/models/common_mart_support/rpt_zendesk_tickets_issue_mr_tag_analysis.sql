{% set ticket_lookback_days = 365 %}

{{ config({
    "tags": ["support", "product"],
    "snowflake_warehouse": generate_warehouse_name('XL')
}) }}

{{ simple_cte([
  ('dim_date', 'dim_date'),
  ('mart_arr', 'mart_arr'),
  ('dim_support_organization', 'dim_support_organization'),
  ('dim_crm_account', 'dim_crm_account'),
  ('dim_issue', 'dim_issue'),
  ('dim_merge_request', 'dim_merge_request'),
  ('fct_support_ticket', 'fct_support_ticket'),
  ('dim_support_ticket', 'dim_support_ticket'),
  ('prep_support_ticket_tags_and_flags', 'prep_support_ticket_tags_and_flags'),
  ('dim_project', 'dim_project')
]) }},

current_fiscal_year_cte AS (
  SELECT current_fiscal_year
  FROM dim_date
  LIMIT 1
),

arr_by_customer AS (
  -- Get current ARR for each account
  SELECT  
    dim_crm_account_id,
    ROUND(SUM(arr), 0) AS total_arr
  FROM mart_arr
  INNER JOIN current_fiscal_year_cte
    ON mart_arr.fiscal_year = current_fiscal_year_cte.current_fiscal_year 
  WHERE LOWER(subscription_status) = 'active'
  GROUP BY dim_crm_account_id
),

customer_support_orgs AS (
  -- Map customers to their support organizations
  SELECT 
    arr_by_customer.dim_crm_account_id,
    arr_by_customer.total_arr,
    dim_support_organization.dim_support_organization_id,
    dim_support_organization.organization_name,
    dim_support_organization.salesforce_account_id,
    dim_crm_account.crm_account_name
  FROM arr_by_customer
  INNER JOIN dim_support_organization
    ON arr_by_customer.dim_crm_account_id = dim_support_organization.salesforce_account_id
  LEFT JOIN dim_crm_account
    ON arr_by_customer.dim_crm_account_id = dim_crm_account.dim_crm_account_id
),

customer_tickets AS (
  -- Get all support tickets for customers within lookback period
  -- Include tickets that have GitLab-related tags (issues or merge requests)
  SELECT 
    customer_support_orgs.dim_crm_account_id,
    customer_support_orgs.total_arr,
    customer_support_orgs.organization_name,
    customer_support_orgs.crm_account_name,
    dim_support_ticket.dim_support_ticket_id,
    dim_support_ticket.ticket_tags_array,
    fct_support_ticket.created_at,
    prep_support_ticket_tags_and_flags.is_engineering_involved,
    prep_support_ticket_tags_and_flags.is_reduced_effort,
    prep_support_ticket_tags_and_flags.has_plan,
    prep_support_ticket_tags_and_flags.is_closed,
    prep_support_ticket_tags_and_flags.satisfaction_score,
    dim_support_ticket.ticket_priority,
    dim_support_ticket.ticket_status,
    dim_support_ticket.support_category,
    dim_support_ticket.gitlab_plan,
    dim_support_ticket.customer_priority
  FROM customer_support_orgs
  INNER JOIN fct_support_ticket
    ON customer_support_orgs.dim_support_organization_id = fct_support_ticket.dim_support_organization_id
  INNER JOIN dim_support_ticket
    ON fct_support_ticket.dim_support_ticket_id = dim_support_ticket.dim_support_ticket_id
  LEFT JOIN prep_support_ticket_tags_and_flags
    ON dim_support_ticket.dim_support_ticket_id = prep_support_ticket_tags_and_flags.dim_support_ticket_id
  WHERE fct_support_ticket.created_at >= CURRENT_DATE - INTERVAL '{{ ticket_lookback_days }} days'
    AND dim_support_ticket.ticket_tags_array IS NOT NULL
    AND (
      ARRAY_TO_STRING(dim_support_ticket.ticket_tags_array, ',') LIKE '%gitlab-org%'
      OR ARRAY_TO_STRING(dim_support_ticket.ticket_tags_array, ',') LIKE '%issue_%_%'
      OR ARRAY_TO_STRING(dim_support_ticket.ticket_tags_array, ',') LIKE '%mr_%_%'
      OR ARRAY_TO_STRING(dim_support_ticket.ticket_tags_array, ',') LIKE '%merge_request%'
    )
),

gitlab_reference_extracts AS (
  -- Extract GitLab issue and merge request references from ticket tags
  SELECT 
    customer_tickets.dim_crm_account_id,
    customer_tickets.total_arr,
    customer_tickets.organization_name,
    customer_tickets.crm_account_name,
    customer_tickets.dim_support_ticket_id,
    customer_tickets.created_at,
    customer_tickets.is_engineering_involved,
    customer_tickets.is_reduced_effort,
    customer_tickets.has_plan,
    customer_tickets.is_closed,
    customer_tickets.satisfaction_score,
    customer_tickets.ticket_priority,
    customer_tickets.ticket_status,
    customer_tickets.support_category,
    customer_tickets.gitlab_plan,
    customer_tickets.customer_priority,
    
    -- Extract individual tags that match GitLab patterns from array
    tag_value.value::STRING AS tag_name,
    
    -- Parse the issue/MR IID from different tag formats using regex
    CASE 
      -- GitLab.org issue patterns
      WHEN tag_name LIKE 'gitlab-org_gitlab_issues_%' 
        THEN REGEXP_SUBSTR(tag_name, 'gitlab-org_gitlab_issues_([0-9]+)', 1, 1, 'i', 1)
      WHEN tag_name LIKE 'gitlab-org_customers-gitlab-com_issues_%' 
        THEN REGEXP_SUBSTR(tag_name, 'gitlab-org_customers-gitlab-com_issues_([0-9]+)', 1, 1, 'i', 1)
      WHEN tag_name LIKE 'gitlab-org_%_issues_%' 
        THEN REGEXP_SUBSTR(tag_name, '_issues_([0-9]+)', 1, 1, 'i', 1)
      -- Project_id_issue_iid format
      WHEN tag_name LIKE 'issue_%_%' AND tag_name NOT LIKE '%gitlab-org%'
        THEN REGEXP_SUBSTR(tag_name, 'issue_[0-9]+_([0-9]+)', 1, 1, 'i', 1)
      -- GitLab.org merge request patterns
      WHEN tag_name LIKE 'gitlab-org_gitlab_mergerequests_%' 
        THEN REGEXP_SUBSTR(tag_name, 'gitlab-org_gitlab_mergerequests_([0-9]+)', 1, 1, 'i', 1)
      WHEN tag_name LIKE 'gitlab-org_%_mergerequests_%' 
        THEN REGEXP_SUBSTR(tag_name, '_mergerequests_([0-9]+)', 1, 1, 'i', 1)
      -- Project_id_mr_iid format
      WHEN tag_name LIKE 'mr_%_%' AND tag_name NOT LIKE '%gitlab-org%'
        THEN REGEXP_SUBSTR(tag_name, 'mr_[0-9]+_([0-9]+)', 1, 1, 'i', 1)
      ELSE NULL
    END AS reference_iid_from_tag,
    
    -- Parse project_id from tags like 'issue_278964_5014' or 'mr_278964_5014' format
    CASE 
      WHEN tag_name LIKE 'issue_%_%' AND tag_name NOT LIKE '%gitlab-org%'
        THEN REGEXP_SUBSTR(tag_name, 'issue_([0-9]+)_[0-9]+', 1, 1, 'i', 1)::NUMBER
      WHEN tag_name LIKE 'mr_%_%' AND tag_name NOT LIKE '%gitlab-org%'
        THEN REGEXP_SUBSTR(tag_name, 'mr_([0-9]+)_[0-9]+', 1, 1, 'i', 1)::NUMBER
      ELSE NULL
    END AS project_id_from_tag,
    
    -- Determine the project path from tag pattern
    CASE 
      WHEN tag_name LIKE 'gitlab-org_gitlab_issues_%' THEN 'gitlab'
      WHEN tag_name LIKE 'gitlab-org_customers-gitlab-com_issues_%' THEN 'customers-gitlab-com'
      WHEN tag_name LIKE 'gitlab-org_cli_issues_%' THEN 'cli'
      WHEN tag_name LIKE 'gitlab-org_omnibus-gitlab_issues_%' THEN 'omnibus-gitlab'
      WHEN tag_name LIKE 'gitlab-org_gitlab-runner_issues_%' THEN 'gitlab-runner'
      WHEN tag_name LIKE 'gitlab-org_gitlab_mergerequests_%' THEN 'gitlab'
      WHEN tag_name LIKE 'gitlab-org_%_mergerequests_%' THEN REGEXP_SUBSTR(tag_name, 'gitlab-org_([^_]+)_mergerequests', 1, 1, 'i', 1)
      -- For project_id format, we'll get project_path from dim_project table
      WHEN tag_name LIKE 'issue_%_%' AND tag_name NOT LIKE '%gitlab-org%' THEN 'from_project_id'
      WHEN tag_name LIKE 'mr_%_%' AND tag_name NOT LIKE '%gitlab-org%' THEN 'from_project_id'
      ELSE 'other'
    END AS project_path_from_tag,
    
    -- Classify reference type (issue vs merge request)
    CASE 
      WHEN tag_name LIKE '%_issues_%' THEN 'issue'
      WHEN tag_name LIKE '%_mergerequests_%' THEN 'merge_request'
      WHEN tag_name LIKE 'issue_%_%' AND tag_name NOT LIKE '%gitlab-org%' THEN 'issue'
      WHEN tag_name LIKE 'mr_%_%' AND tag_name NOT LIKE '%gitlab-org%' THEN 'merge_request'
      ELSE 'other'
    END AS reference_type
  FROM customer_tickets,
  LATERAL FLATTEN(customer_tickets.ticket_tags_array) AS tag_value
  WHERE (
    tag_name LIKE '%gitlab-org%' 
    AND (tag_name LIKE '%_issues_%' OR tag_name LIKE '%_mergerequests_%')
  )
  OR (tag_name LIKE 'issue_%_%' AND tag_name NOT LIKE '%gitlab-org%')
  OR (tag_name LIKE 'mr_%_%' AND tag_name NOT LIKE '%gitlab-org%')
),

tickets_with_gitlab_references AS (
  -- Filter and clean the extracted references
  SELECT 
    gitlab_reference_extracts.dim_crm_account_id,
    gitlab_reference_extracts.total_arr,
    gitlab_reference_extracts.organization_name,
    gitlab_reference_extracts.crm_account_name,
    gitlab_reference_extracts.dim_support_ticket_id,
    gitlab_reference_extracts.created_at,
    gitlab_reference_extracts.is_engineering_involved,
    gitlab_reference_extracts.is_reduced_effort,
    gitlab_reference_extracts.has_plan,
    gitlab_reference_extracts.is_closed,
    gitlab_reference_extracts.satisfaction_score,
    gitlab_reference_extracts.ticket_priority,
    gitlab_reference_extracts.ticket_status,
    gitlab_reference_extracts.support_category,
    gitlab_reference_extracts.gitlab_plan,
    gitlab_reference_extracts.customer_priority,
    gitlab_reference_extracts.tag_name AS gitlab_tag,
    gitlab_reference_extracts.reference_iid_from_tag::NUMBER AS reference_iid,
    gitlab_reference_extracts.project_id_from_tag,
    gitlab_reference_extracts.project_path_from_tag,
    gitlab_reference_extracts.reference_type
  FROM gitlab_reference_extracts
  WHERE gitlab_reference_extracts.reference_iid_from_tag IS NOT NULL
    AND gitlab_reference_extracts.reference_iid_from_tag != ''
),

issue_label_parsing AS (
  -- Parse labels from dim_issue to extract group, section, and category values
  SELECT 
    dim_issue.issue_id,
    dim_issue.issue_internal_id,
    dim_issue.dim_project_sk,
    dim_issue.issue_title,
    dim_issue.issue_type,
    dim_issue.severity,
    dim_issue.priority,
    dim_issue.milestone_title,
    dim_issue.weight,
    dim_issue.labels,
    dim_issue.created_at,
    dim_issue.updated_at,
    dim_issue.issue_closed_at,
    dim_issue.issue_url,
    
    -- Extract group, section, and category from labels
    MAX(CASE 
        WHEN label_value.value::STRING LIKE 'group::%' 
        THEN REGEXP_SUBSTR(label_value.value::STRING, 'group::(.+)', 1, 1, 'i', 1)
    END) AS group_value,
    
    MAX(CASE 
        WHEN label_value.value::STRING LIKE 'section::%' 
        THEN REGEXP_SUBSTR(label_value.value::STRING, 'section::(.+)', 1, 1, 'i', 1)
    END) AS section_value,
    
    -- Extract all categories and combine them
    LISTAGG(
        CASE 
            WHEN label_value.value::STRING LIKE 'category:%' 
            THEN REGEXP_SUBSTR(label_value.value::STRING, 'category:(.+)', 1, 1, 'i', 1)
        END, ', '
    ) WITHIN GROUP (ORDER BY label_value.value::STRING) AS category_value,
    
    -- Extract stage information
    MAX(CASE 
        WHEN label_value.value::STRING LIKE 'devops::%' 
        THEN REGEXP_SUBSTR(label_value.value::STRING, 'devops::(.+)', 1, 1, 'i', 1)
    END) AS stage_value,
    
    -- Extract type information
    MAX(CASE 
        WHEN label_value.value::STRING LIKE 'type::%' 
        THEN REGEXP_SUBSTR(label_value.value::STRING, 'type::(.+)', 1, 1, 'i', 1)
    END) AS type_value
    
  FROM dim_issue,
  LATERAL FLATTEN(dim_issue.labels) AS label_value
  GROUP BY 
    dim_issue.issue_id,
    dim_issue.issue_internal_id,
    dim_issue.dim_project_sk,
    dim_issue.issue_title,
    dim_issue.issue_type,
    dim_issue.severity,
    dim_issue.priority,
    dim_issue.milestone_title,
    dim_issue.weight,
    dim_issue.labels,
    dim_issue.created_at,
    dim_issue.updated_at,
    dim_issue.issue_closed_at,
    dim_issue.issue_url
),

merge_request_label_parsing AS (
  -- Parse labels from dim_merge_request to extract group, section, and category values
  SELECT 
    dim_merge_request.merge_request_id,
    dim_merge_request.merge_request_internal_id,
    dim_merge_request.dim_project_sk,
    dim_merge_request.merge_request_title,
    dim_merge_request.merge_request_state,
    dim_merge_request.merge_request_status,
    dim_merge_request.labels,
    dim_merge_request.created_at,
    dim_merge_request.updated_at,
    dim_merge_request.merged_at,
    
    -- Extract group, section, and category from labels
    MAX(CASE 
        WHEN label_value.value::STRING LIKE 'group::%' 
        THEN REGEXP_SUBSTR(label_value.value::STRING, 'group::(.+)', 1, 1, 'i', 1)
    END) AS group_value,
    
    MAX(CASE 
        WHEN label_value.value::STRING LIKE 'section::%' 
        THEN REGEXP_SUBSTR(label_value.value::STRING, 'section::(.+)', 1, 1, 'i', 1)
    END) AS section_value,
    
    -- Extract all categories and combine them
    LISTAGG(
        CASE 
            WHEN label_value.value::STRING LIKE 'category:%' 
            THEN REGEXP_SUBSTR(label_value.value::STRING, 'category:(.+)', 1, 1, 'i', 1)
        END, ', '
    ) WITHIN GROUP (ORDER BY label_value.value::STRING) AS category_value,
    
    -- Extract stage information
    MAX(CASE 
        WHEN label_value.value::STRING LIKE 'devops::%' 
        THEN REGEXP_SUBSTR(label_value.value::STRING, 'devops::(.+)', 1, 1, 'i', 1)
    END) AS stage_value,
    
    -- Extract type information
    MAX(CASE 
        WHEN label_value.value::STRING LIKE 'type::%' 
        THEN REGEXP_SUBSTR(label_value.value::STRING, 'type::(.+)', 1, 1, 'i', 1)
    END) AS type_value
    
  FROM dim_merge_request,
  LATERAL FLATTEN(dim_merge_request.labels) AS label_value
  WHERE dim_merge_request.labels IS NOT NULL
  GROUP BY 
    dim_merge_request.merge_request_id,
    dim_merge_request.merge_request_internal_id,
    dim_merge_request.dim_project_sk,
    dim_merge_request.merge_request_title,
    dim_merge_request.merge_request_state,
    dim_merge_request.merge_request_status,
    dim_merge_request.labels,
    dim_merge_request.created_at,
    dim_merge_request.updated_at,
    dim_merge_request.merged_at
),

enriched_ticket_references AS (
  -- Join with GitLab issue and merge request data to get full details
  SELECT 
    tickets_with_gitlab_references.*,
    
    -- Issue-specific fields
    CASE WHEN tickets_with_gitlab_references.reference_type = 'issue' 
      THEN issue_label_parsing.issue_id 
      ELSE NULL 
    END AS issue_id,
    
    CASE WHEN tickets_with_gitlab_references.reference_type = 'issue' 
      THEN issue_label_parsing.issue_title 
      ELSE NULL 
    END AS issue_title,
    
    CASE WHEN tickets_with_gitlab_references.reference_type = 'issue' 
      THEN issue_label_parsing.issue_type 
      ELSE NULL 
    END AS issue_type,
    
    CASE WHEN tickets_with_gitlab_references.reference_type = 'issue' 
      THEN issue_label_parsing.severity 
      ELSE NULL 
    END AS issue_severity,
    
    CASE WHEN tickets_with_gitlab_references.reference_type = 'issue' 
      THEN issue_label_parsing.priority 
      ELSE NULL 
    END AS issue_priority,
    
    CASE WHEN tickets_with_gitlab_references.reference_type = 'issue' 
      THEN issue_label_parsing.issue_created_at 
      ELSE NULL 
    END AS issue_created_at,
    
    CASE WHEN tickets_with_gitlab_references.reference_type = 'issue' 
      THEN issue_label_parsing.issue_closed_at 
      ELSE NULL 
    END AS issue_closed_at,
    
    CASE WHEN tickets_with_gitlab_references.reference_type = 'issue' 
      THEN issue_label_parsing.issue_url 
      ELSE NULL 
    END AS issue_url,
    
    -- Merge request-specific fields
    CASE WHEN tickets_with_gitlab_references.reference_type = 'merge_request' 
      THEN merge_request_label_parsing.merge_request_id 
      ELSE NULL 
    END AS merge_request_id,
    
    CASE WHEN tickets_with_gitlab_references.reference_type = 'merge_request' 
      THEN merge_request_label_parsing.merge_request_title 
      ELSE NULL 
    END AS merge_request_title,
    
    CASE WHEN tickets_with_gitlab_references.reference_type = 'merge_request' 
      THEN merge_request_label_parsing.merge_request_state 
      ELSE NULL 
    END AS merge_request_state,
    
    CASE WHEN tickets_with_gitlab_references.reference_type = 'merge_request' 
      THEN merge_request_label_parsing.merge_request_status 
      ELSE NULL 
    END AS merge_request_status,
    
    CASE WHEN tickets_with_gitlab_references.reference_type = 'merge_request' 
      THEN merge_request_label_parsing.created_at 
      ELSE NULL 
    END AS merge_request_created_at,
    
    CASE WHEN tickets_with_gitlab_references.reference_type = 'merge_request' 
      THEN merge_request_label_parsing.merged_at 
      ELSE NULL 
    END AS merge_request_merged_at,
    
    -- Product categorization (from either issue or MR labels)
    COALESCE(
      CASE WHEN tickets_with_gitlab_references.reference_type = 'issue' 
        THEN issue_label_parsing.group_value 
        ELSE NULL 
      END,
      CASE WHEN tickets_with_gitlab_references.reference_type = 'merge_request' 
        THEN merge_request_label_parsing.group_value 
        ELSE NULL 
      END
    ) AS product_group,
    
    COALESCE(
      CASE WHEN tickets_with_gitlab_references.reference_type = 'issue' 
        THEN issue_label_parsing.section_value 
        ELSE NULL 
      END,
      CASE WHEN tickets_with_gitlab_references.reference_type = 'merge_request' 
        THEN merge_request_label_parsing.section_value 
        ELSE NULL 
      END
    ) AS product_section,
    
    COALESCE(
      CASE WHEN tickets_with_gitlab_references.reference_type = 'issue' 
        THEN issue_label_parsing.category_value 
        ELSE NULL 
      END,
      CASE WHEN tickets_with_gitlab_references.reference_type = 'merge_request' 
        THEN merge_request_label_parsing.category_value 
        ELSE NULL 
      END
    ) AS product_category,
    
    COALESCE(
      CASE WHEN tickets_with_gitlab_references.reference_type = 'issue' 
        THEN issue_label_parsing.stage_value 
        ELSE NULL 
      END,
      CASE WHEN tickets_with_gitlab_references.reference_type = 'merge_request' 
        THEN merge_request_label_parsing.stage_value 
        ELSE NULL 
      END
    ) AS product_stage,
    
    COALESCE(
      CASE WHEN tickets_with_gitlab_references.reference_type = 'issue' 
        THEN issue_label_parsing.type_value 
        ELSE NULL 
      END,
      CASE WHEN tickets_with_gitlab_references.reference_type = 'merge_request' 
        THEN merge_request_label_parsing.type_value 
        ELSE NULL 
      END
    ) AS reference_type_label,
    
    -- Project information
    COALESCE(
      tickets_with_gitlab_references.project_id_from_tag,
      CASE WHEN tickets_with_gitlab_references.reference_type = 'issue' 
        THEN issue_label_parsing.dim_project_sk 
        ELSE NULL 
      END,
      CASE WHEN tickets_with_gitlab_references.reference_type = 'merge_request' 
        THEN merge_request_label_parsing.dim_project_sk 
        ELSE NULL 
      END
    ) AS project_id,
    
    -- Get project path from dim_project when available
    dim_project.project_path AS project_path_resolved
    
  FROM tickets_with_gitlab_references
  LEFT JOIN issue_label_parsing
    ON tickets_with_gitlab_references.reference_type = 'issue'
    AND tickets_with_gitlab_references.reference_iid = issue_label_parsing.issue_internal_id 
    AND (
      tickets_with_gitlab_references.project_id_from_tag = issue_label_parsing.dim_project_sk
      OR tickets_with_gitlab_references.project_id_from_tag IS NULL
    )
  LEFT JOIN merge_request_label_parsing
    ON tickets_with_gitlab_references.reference_type = 'merge_request'
    AND tickets_with_gitlab_references.reference_iid = merge_request_label_parsing.merge_request_internal_id
    AND (
      tickets_with_gitlab_references.project_id_from_tag = merge_request_label_parsing.dim_project_sk
      OR tickets_with_gitlab_references.project_id_from_tag IS NULL
    )
  LEFT JOIN dim_project
    ON COALESCE(
      tickets_with_gitlab_references.project_id_from_tag,
      CASE WHEN tickets_with_gitlab_references.reference_type = 'issue' 
        THEN issue_label_parsing.dim_project_sk 
        ELSE NULL 
      END,
      CASE WHEN tickets_with_gitlab_references.reference_type = 'merge_request' 
        THEN merge_request_label_parsing.dim_project_sk 
        ELSE NULL 
      END
    ) = dim_project.dim_project_sk
),

ticket_level_aggregation AS (
  -- Aggregate at ticket level to get summary metrics per ticket
  SELECT 
    enriched_ticket_references.dim_support_ticket_id,
    enriched_ticket_references.dim_crm_account_id,
    enriched_ticket_references.total_arr,
    enriched_ticket_references.organization_name,
    enriched_ticket_references.crm_account_name,
    enriched_ticket_references.created_at AS ticket_created_at,
    enriched_ticket_references.is_engineering_involved,
    enriched_ticket_references.is_reduced_effort,
    enriched_ticket_references.has_plan,
    enriched_ticket_references.is_closed,
    enriched_ticket_references.satisfaction_score,
    enriched_ticket_references.ticket_priority,
    enriched_ticket_references.ticket_status,
    enriched_ticket_references.support_category,
    enriched_ticket_references.gitlab_plan,
    enriched_ticket_references.customer_priority,
    
    -- Count of references by type
    COUNT(DISTINCT CASE WHEN enriched_ticket_references.reference_type = 'issue' 
      THEN enriched_ticket_references.reference_iid END) AS total_issue_references,
    COUNT(DISTINCT CASE WHEN enriched_ticket_references.reference_type = 'merge_request' 
      THEN enriched_ticket_references.reference_iid END) AS total_mr_references,
    COUNT(DISTINCT enriched_ticket_references.reference_iid) AS total_references,
    
    -- Lists of referenced items
    LISTAGG(DISTINCT CASE WHEN enriched_ticket_references.reference_type = 'issue' 
      THEN enriched_ticket_references.reference_iid::STRING END, ', ') 
      WITHIN GROUP (ORDER BY (SELECT NULL)) AS referenced_issue_iids,
    LISTAGG(DISTINCT CASE WHEN enriched_ticket_references.reference_type = 'merge_request' 
      THEN enriched_ticket_references.reference_iid::STRING END, ', ') 
      WITHIN GROUP (ORDER BY (SELECT NULL)) AS referenced_mr_iids,
    
    -- Product categorization (prioritize most specific available)
    LISTAGG(DISTINCT enriched_ticket_references.product_group, ', ') 
      WITHIN GROUP (ORDER BY enriched_ticket_references.product_group) AS product_groups,
    LISTAGG(DISTINCT enriched_ticket_references.product_section, ', ') 
      WITHIN GROUP (ORDER BY enriched_ticket_references.product_section) AS product_sections,
    LISTAGG(DISTINCT enriched_ticket_references.product_category, ', ') 
      WITHIN GROUP (ORDER BY enriched_ticket_references.product_category) AS product_categories,
    LISTAGG(DISTINCT enriched_ticket_references.product_stage, ', ') 
      WITHIN GROUP (ORDER BY enriched_ticket_references.product_stage) AS product_stages,
    LISTAGG(DISTINCT enriched_ticket_references.reference_type_label, ', ') 
      WITHIN GROUP (ORDER BY enriched_ticket_references.reference_type_label) AS reference_type_labels,
    
    -- Project information
    LISTAGG(DISTINCT enriched_ticket_references.project_path_resolved, ', ') 
      WITHIN GROUP (ORDER BY enriched_ticket_references.project_path_resolved) AS project_paths,
    LISTAGG(DISTINCT enriched_ticket_references.project_id::STRING, ', ') 
      WITHIN GROUP (ORDER BY enriched_ticket_references.project_id) AS project_ids,
    
    -- Issue-specific aggregations
    LISTAGG(DISTINCT enriched_ticket_references.issue_title, ' | ') 
      WITHIN GROUP (ORDER BY enriched_ticket_references.issue_title) AS issue_titles,
    LISTAGG(DISTINCT enriched_ticket_references.issue_type, ', ') 
      WITHIN GROUP (ORDER BY enriched_ticket_references.issue_type) AS issue_types,
    LISTAGG(DISTINCT enriched_ticket_references.issue_severity, ', ') 
      WITHIN GROUP (ORDER BY enriched_ticket_references.issue_severity) AS issue_severities,
    LISTAGG(DISTINCT enriched_ticket_references.issue_priority, ', ') 
      WITHIN GROUP (ORDER BY enriched_ticket_references.issue_priority) AS issue_priorities,
    
    -- MR-specific aggregations
    LISTAGG(DISTINCT enriched_ticket_references.merge_request_title, ' | ') 
      WITHIN GROUP (ORDER BY enriched_ticket_references.merge_request_title) AS merge_request_titles,
    LISTAGG(DISTINCT enriched_ticket_references.merge_request_state, ', ') 
      WITHIN GROUP (ORDER BY enriched_ticket_references.merge_request_state) AS merge_request_states,
    LISTAGG(DISTINCT enriched_ticket_references.merge_request_status, ', ') 
      WITHIN GROUP (ORDER BY enriched_ticket_references.merge_request_status) AS merge_request_statuses,
    
    -- Date ranges
    MIN(enriched_ticket_references.issue_created_at) AS earliest_issue_created_at,
    MAX(enriched_ticket_references.issue_closed_at) AS latest_issue_closed_at,
    MIN(enriched_ticket_references.merge_request_created_at) AS earliest_mr_created_at,
    MAX(enriched_ticket_references.merge_request_merged_at) AS latest_mr_merged_at
    
  FROM enriched_ticket_references
  GROUP BY 
    enriched_ticket_references.dim_support_ticket_id,
    enriched_ticket_references.dim_crm_account_id,
    enriched_ticket_references.total_arr,
    enriched_ticket_references.organization_name,
    enriched_ticket_references.crm_account_name,
    enriched_ticket_references.created_at,
    enriched_ticket_references.is_engineering_involved,
    enriched_ticket_references.is_reduced_effort,
    enriched_ticket_references.has_plan,
    enriched_ticket_references.is_closed,
    enriched_ticket_references.satisfaction_score,
    enriched_ticket_references.ticket_priority,
    enriched_ticket_references.ticket_status,
    enriched_ticket_references.support_category,
    enriched_ticket_references.gitlab_plan,
    enriched_ticket_references.customer_priority
),

final AS (
  -- Final output with calculated fields and time-based partitioning
  SELECT 
    -- Primary identifiers
    ticket_level_aggregation.dim_support_ticket_id,
    ticket_level_aggregation.dim_crm_account_id,
    
    -- Customer information
    ticket_level_aggregation.organization_name,
    ticket_level_aggregation.crm_account_name,
    ticket_level_aggregation.total_arr,
    
    -- Ticket metadata
    ticket_level_aggregation.ticket_created_at,
    DATE_TRUNC('month', ticket_level_aggregation.ticket_created_at) AS ticket_created_month,
    DATE_TRUNC('quarter', ticket_level_aggregation.ticket_created_at) AS ticket_created_quarter,
    DATE_TRUNC('year', ticket_level_aggregation.ticket_created_at) AS ticket_created_year,
    ticket_level_aggregation.ticket_priority,
    ticket_level_aggregation.ticket_status,
    ticket_level_aggregation.support_category,
    ticket_level_aggregation.gitlab_plan,
    ticket_level_aggregation.customer_priority,
    
    -- Support metrics
    ticket_level_aggregation.is_engineering_involved,
    ticket_level_aggregation.is_reduced_effort,
    ticket_level_aggregation.has_plan,
    ticket_level_aggregation.is_closed,
    ticket_level_aggregation.satisfaction_score,
    
    -- Reference counts
    ticket_level_aggregation.total_issue_references,
    ticket_level_aggregation.total_mr_references,
    ticket_level_aggregation.total_references,
    
    -- Referenced items
    ticket_level_aggregation.referenced_issue_iids,
    ticket_level_aggregation.referenced_mr_iids,
    
    -- Product categorization
    ticket_level_aggregation.product_groups,
    ticket_level_aggregation.product_sections,
    ticket_level_aggregation.product_categories,
    ticket_level_aggregation.product_stages,
    ticket_level_aggregation.reference_type_labels,
    
    -- Primary product group (first one for filtering/grouping)
    SPLIT_PART(ticket_level_aggregation.product_groups, ', ', 1) AS primary_product_group,
    SPLIT_PART(ticket_level_aggregation.product_sections, ', ', 1) AS primary_product_section,
    SPLIT_PART(ticket_level_aggregation.product_categories, ', ', 1) AS primary_product_category,
    SPLIT_PART(ticket_level_aggregation.product_stages, ', ', 1) AS primary_product_stage,
    
    -- Project information
    ticket_level_aggregation.project_paths,
    ticket_level_aggregation.project_ids,
    
    -- Issue details
    ticket_level_aggregation.issue_titles,
    ticket_level_aggregation.issue_types,
    ticket_level_aggregation.issue_severities,
    ticket_level_aggregation.issue_priorities,
    ticket_level_aggregation.earliest_issue_created_at,
    ticket_level_aggregation.latest_issue_closed_at,
    
    -- MR details
    ticket_level_aggregation.merge_request_titles,
    ticket_level_aggregation.merge_request_states,
    ticket_level_aggregation.merge_request_statuses,
    ticket_level_aggregation.earliest_mr_created_at,
    ticket_level_aggregation.latest_mr_merged_at,
    
    -- Calculated fields
    CASE 
      WHEN ticket_level_aggregation.total_issue_references > 0 
        AND ticket_level_aggregation.total_mr_references > 0 
        THEN 'Mixed (Issues + MRs)'
      WHEN ticket_level_aggregation.total_issue_references > 0 
        THEN 'Issues Only'
      WHEN ticket_level_aggregation.total_mr_references > 0 
        THEN 'MRs Only'
      ELSE 'Unknown'
    END AS reference_pattern,
    
    -- Time to resolution metrics (for closed tickets)
    CASE 
      WHEN ticket_level_aggregation.is_closed 
        AND ticket_level_aggregation.latest_issue_closed_at IS NOT NULL
        THEN DATEDIFF('day', ticket_level_aggregation.ticket_created_at, ticket_level_aggregation.latest_issue_closed_at)
      ELSE NULL
    END AS days_ticket_to_issue_resolution,
    
    CASE 
      WHEN ticket_level_aggregation.is_closed 
        AND ticket_level_aggregation.latest_mr_merged_at IS NOT NULL
        THEN DATEDIFF('day', ticket_level_aggregation.ticket_created_at, ticket_level_aggregation.latest_mr_merged_at)
      ELSE NULL
    END AS days_ticket_to_mr_merge,
    
    -- ARR segmentation
    CASE 
      WHEN ticket_level_aggregation.total_arr >= 100000 THEN 'Large (100K+)'
      WHEN ticket_level_aggregation.total_arr >= 50000 THEN 'Mid-Market (50K-100K)'
      WHEN ticket_level_aggregation.total_arr >= 10000 THEN 'SMB (10K-50K)'
      WHEN ticket_level_aggregation.total_arr > 0 THEN 'Small (<10K)'
      ELSE 'No ARR'
    END AS arr_segment,
    
    -- Engineering involvement classification
    CASE 
      WHEN ticket_level_aggregation.is_engineering_involved 
        AND ticket_level_aggregation.total_references > 0 
        THEN 'Engineering + GitLab References'
      WHEN ticket_level_aggregation.is_engineering_involved 
        THEN 'Engineering Only'
      WHEN ticket_level_aggregation.total_references > 0 
        THEN 'GitLab References Only'
      ELSE 'Neither'
    END AS engineering_involvement_type
    
  FROM ticket_level_aggregation
)

SELECT *
FROM final
ORDER BY total_arr DESC, ticket_created_at DESC