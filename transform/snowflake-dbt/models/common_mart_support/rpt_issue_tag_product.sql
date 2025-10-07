--Extracts issue & MR tags linked to Zendesk tickets and relates them to their corresponding product metadata 
{{ simple_cte([
    ('dim_support_ticket', 'dim_support_ticket'),
    ('fct_support_ticket', 'fct_support_ticket'),
    ('dim_issue', 'dim_issue')
    ('mart_user_request', 'mart_user_request')
]) }},

ticket_tags_unnested AS (
  -- Splitting the tags string so each tag gets its own row
  SELECT DISTINCT
    dim_support_ticket.dim_support_ticket_id,
    TRIM(tag.value) AS tag,
    fct_support_ticket.created_at,
    fct_support_ticket.solved_at
  FROM dim_support_ticket
  LEFT JOIN fct_support_ticket
    ON dim_support_ticket.dim_support_ticket_id = fct_support_ticket.dim_support_ticket_id,
    LATERAL SPLIT_TO_TABLE(dim_support_ticket.ticket_tags, ',') AS tag
  --WHERE -- filtering at this level -brain hurts when I try any other way :) 
    --fct_support_ticket.created_at BETWEEN '2025-09-21' AND '2025-09-27'
    --fct_support_ticket.solved_at BETWEEN '2025-09-21' AND '2025-09-27'
),

ticket_tags_aggregated AS (
  -- Aggregating by tags to get counts
  -- Groups all tickets by their tag and counts how many tickets share each tag
  SELECT
    tag,
    COUNT(DISTINCT dim_support_ticket_id) AS ticket_count,
    LISTAGG(DISTINCT dim_support_ticket_id, ', ') WITHIN GROUP 
      (ORDER BY dim_support_ticket_id) AS ticket_ids
  FROM ticket_tags_unnested
  WHERE
    (tag ILIKE '%_mergerequest_%'
     OR tag ILIKE '%_issue_%')
    AND (tag ILIKE '%gitlab-com%'
         OR tag ILIKE '%gitlab-org%')
  GROUP BY tag
),

tag_parsed AS (
  -- Parse tags to extract URL components
  -- Extracts the issue/MR number and builds the URL path by converting underscores to slashes
  SELECT
    tag,
    ticket_count,
    ticket_ids,
    -- Extract issue/MR number from the end of the tag
    REGEXP_SUBSTR(tag, '[0-9]+$') AS issue_mr_number,
    -- Determine if it's an issue or merge request
    CASE 
      WHEN tag ILIKE '%_issue_%' THEN 'issue'
      WHEN tag ILIKE '%_mergerequest_%' THEN 'merge_request'
    END AS issue_or_mr_type,
    -- Build the URL path from the tag
    REPLACE(
      REGEXP_REPLACE(
        tag, 
        '_(issue|mergerequest)_[0-9]+$', 
        ''
      ),
      '_',
      '/'
    ) AS url_path
  FROM ticket_tags_aggregated
),

tag_with_urls AS (
  -- Construct full GitLab URLs from parsed components
  SELECT
    tag,
    ticket_count,
    ticket_ids,
    issue_or_mr_type,
    issue_mr_number,
    CASE 
      WHEN issue_or_mr_type = 'merge_request' 
        THEN 'https://gitlab.com/' || url_path || '/-/merge_requests/' || issue_mr_number
      ELSE 'https://gitlab.com/' || url_path || '/-/issues/' || issue_mr_number
    END AS gitlab_url
  FROM tag_parsed
  WHERE issue_mr_number IS NOT NULL
),

issue_data AS (
  -- Pull issue data from dim_issue and enrich with product info from mart_user_request
  -- Combines core issue metadata (title, state, severity) with product categorization
  SELECT
    dim_issue.issue_id,
    dim_issue.issue_internal_id,
    dim_issue.issue_title,
    dim_issue.issue_url,
    dim_issue.issue_state,
    dim_issue.issue_type,
    dim_issue.milestone_title,
    dim_issue.severity,
    dim_issue.priority,
    dim_issue.created_at,
    dim_issue.issue_closed_at,
    dim_issue.updated_at,
    dim_issue.weight,
    mart_user_request.product_group,
    mart_user_request.product_stage,
    mart_user_request.product_category,
    -- Extract the last number from the issue URL for matching
    REGEXP_SUBSTR(dim_issue.issue_url, '[0-9]+$') AS issue_number_from_url
  FROM dim_issue
  LEFT JOIN mart_user_request
    ON dim_issue.dim_issue_id = mart_user_request.issue_id
  WHERE dim_issue.issue_url IS NOT NULL
),

tag_issue_match AS (
  -- Join tag data with issue details by matching issue numbers
  -- Matches the issue number from the tag (e.g., "20592" from "gitlab-com_gl-infra_production_issue_20592") 
  -- with the issue number at the end of the stored issue URL (e.g., "20592" from 
  -- "https://gitlab.com/gitlab-com/gl-infra/production/-/issues/20592")
  -- Uses ROW_NUMBER to deduplicate when multiple issues match, keeping the most recently updated
  SELECT
    tag_with_urls.tag,
    tag_with_urls.ticket_count,
    tag_with_urls.ticket_ids,
    tag_with_urls.gitlab_url,
    tag_with_urls.issue_or_mr_type,
    tag_with_urls.issue_mr_number,
    issue_data.issue_id,
    issue_data.issue_title,
    issue_data.issue_url,
    issue_data.issue_state,
    issue_data.issue_type,
    issue_data.milestone_title,
    issue_data.severity,
    issue_data.priority,
    issue_data.weight,
    issue_data.created_at,
    issue_data.issue_closed_at,
    issue_data.updated_at,
    issue_data.product_group,
    issue_data.product_stage,
    issue_data.product_category,
    -- Add row number to identify duplicates (orders by most recently updated first)
    ROW_NUMBER() OVER (PARTITION BY tag_with_urls.tag ORDER BY issue_data.updated_at DESC NULLS LAST) AS rn
  FROM tag_with_urls
  LEFT JOIN issue_data
    ON tag_with_urls.issue_mr_number = issue_data.issue_number_from_url
)

-- Final result: One row per tag with ticket counts and associated issue metadata
-- Filters to rn=1 to keep only the most recently updated issue when there are duplicates
SELECT 
  tag,
  ticket_count,
  ticket_ids,
  gitlab_url,
  issue_or_mr_type,
  issue_id,
  issue_title,
  issue_url,
  issue_state,
  issue_type,
  severity,
  priority,
  milestone_title,
  product_group,
  product_stage,
  product_category,
  weight,
  created_at,
  issue_closed_at,
  updated_at
FROM tag_issue_match
WHERE rn = 1  -- Only keep the first match per tag (most recently updated)
ORDER BY ticket_count DESC