-- Simplified Support Ticket Issues Report
-- Grain: dim_support_ticket_id
-- Includes: salesforce_account_id, group, section from GitLab issues referenced in ticket tags

{{ simple_cte([
  ('dim_support_organization', 'dim_support_organization'),
  ('dim_crm_account', 'dim_crm_account'),
  ('dim_issue', 'dim_issue'),
  ('fct_support_ticket', 'fct_support_ticket'),
  ('dim_support_ticket', 'dim_support_ticket')
]) }},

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
    tickets_with_valid_issues.dim_support_ticket_id,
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
    fct_support_ticket.created_at AS ticket_created_at
    
  FROM tickets_with_valid_issues
  INNER JOIN fct_support_ticket
    ON tickets_with_valid_issues.dim_support_ticket_id = fct_support_ticket.dim_support_ticket_id
  INNER JOIN dim_support_organization
    ON fct_support_ticket.dim_support_organization_id = dim_support_organization.dim_support_organization_id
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
  ticket_created_at
FROM final_report
ORDER BY dim_support_ticket_id