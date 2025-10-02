-- Performance and data volume tests for rpt_zendesk_tickets_issue_mr_tag_analysis

-- Test 1: Check for reasonable data volume (should have tickets from recent periods)
{{ config(severity='warn') }}

WITH recent_ticket_count AS (
    SELECT COUNT(*) as ticket_count
    FROM {{ ref('rpt_zendesk_tickets_issue_mr_tag_analysis') }}
    WHERE ticket_created_at >= CURRENT_DATE - INTERVAL '90 days'
),
total_ticket_count AS (
    SELECT COUNT(*) as total_count
    FROM {{ ref('rpt_zendesk_tickets_issue_mr_tag_analysis') }}
)

SELECT 
    'Data Volume Check' as test_name,
    recent_ticket_count.ticket_count as recent_tickets,
    total_ticket_count.total_count as total_tickets,
    CASE 
        WHEN recent_ticket_count.ticket_count = 0 THEN 'No recent tickets found'
        WHEN total_ticket_count.total_count = 0 THEN 'No tickets found at all'
        ELSE 'OK'
    END as status
FROM recent_ticket_count
CROSS JOIN total_ticket_count
WHERE recent_ticket_count.ticket_count = 0 OR total_ticket_count.total_count = 0

UNION ALL

-- Test 2: Check for reasonable GitLab reference distribution
WITH reference_stats AS (
    SELECT 
        COUNT(*) as total_tickets,
        COUNT(CASE WHEN total_references > 0 THEN 1 END) as tickets_with_references,
        COUNT(CASE WHEN total_issue_references > 0 THEN 1 END) as tickets_with_issues,
        COUNT(CASE WHEN total_mr_references > 0 THEN 1 END) as tickets_with_mrs
    FROM {{ ref('rpt_zendesk_tickets_issue_mr_tag_analysis') }}
)

SELECT 
    'Reference Distribution Check' as test_name,
    total_tickets,
    tickets_with_references,
    ROUND(tickets_with_references::FLOAT / NULLIF(total_tickets, 0) * 100, 2) as pct_with_references
FROM reference_stats
WHERE total_tickets > 0 
  AND (tickets_with_references::FLOAT / total_tickets) > 0.5  -- Flag if more than 50% have references (seems high)

UNION ALL

-- Test 3: Check for data freshness (most recent ticket should be reasonably recent)
WITH freshness_check AS (
    SELECT 
        MAX(ticket_created_at) as latest_ticket_date,
        CURRENT_DATE - MAX(ticket_created_at)::DATE as days_since_latest
    FROM {{ ref('rpt_zendesk_tickets_issue_mr_tag_analysis') }}
)

SELECT 
    'Data Freshness Check' as test_name,
    latest_ticket_date,
    days_since_latest,
    'Data may be stale' as status
FROM freshness_check
WHERE days_since_latest > 7  -- Flag if latest ticket is more than 7 days old

UNION ALL

-- Test 4: Check for extreme outliers in reference counts
WITH outlier_check AS (
    SELECT 
        dim_support_ticket_id,
        total_references,
        total_issue_references,
        total_mr_references
    FROM {{ ref('rpt_zendesk_tickets_issue_mr_tag_analysis') }}
    WHERE total_references > 50  -- Flag tickets with unusually high reference counts
       OR total_issue_references > 30
       OR total_mr_references > 30
)

SELECT 
    'Outlier Check' as test_name,
    dim_support_ticket_id,
    total_references,
    'Unusually high reference count' as status
FROM outlier_check

UNION ALL

-- Test 5: Check for missing critical fields in tickets with references
WITH missing_data_check AS (
    SELECT 
        dim_support_ticket_id,
        total_references,
        CASE 
            WHEN referenced_issue_iids IS NULL AND total_issue_references > 0 THEN 'Missing issue IIDs'
            WHEN referenced_mr_iids IS NULL AND total_mr_references > 0 THEN 'Missing MR IIDs'
            WHEN project_paths IS NULL AND total_references > 0 THEN 'Missing project paths'
            WHEN project_ids IS NULL AND total_references > 0 THEN 'Missing project IDs'
            ELSE NULL
        END as missing_field
    FROM {{ ref('rpt_zendesk_tickets_issue_mr_tag_analysis') }}
    WHERE total_references > 0
)

SELECT 
    'Missing Data Check' as test_name,
    dim_support_ticket_id,
    missing_field as status
FROM missing_data_check
WHERE missing_field IS NOT NULL