-- Custom data quality tests for rpt_zendesk_tickets_issue_mr_tag_analysis

-- Test 1: Ensure that tickets with GitLab references have valid reference patterns
{{ config(severity='error') }}

SELECT 
    dim_support_ticket_id,
    total_references,
    total_issue_references,
    total_mr_references,
    reference_pattern
FROM {{ ref('rpt_zendesk_tickets_issue_mr_tag_analysis') }}
WHERE total_references > 0
  AND reference_pattern NOT IN ('Issues Only', 'MRs Only', 'Mixed (Issues + MRs)')

UNION ALL

-- Test 2: Ensure that tickets with no references have 'Unknown' pattern
SELECT 
    dim_support_ticket_id,
    total_references,
    total_issue_references,
    total_mr_references,
    reference_pattern
FROM {{ ref('rpt_zendesk_tickets_issue_mr_tag_analysis') }}
WHERE total_references = 0
  AND reference_pattern != 'Unknown'

UNION ALL

-- Test 3: Ensure that reference pattern matches actual reference counts
SELECT 
    dim_support_ticket_id,
    total_references,
    total_issue_references,
    total_mr_references,
    reference_pattern
FROM {{ ref('rpt_zendesk_tickets_issue_mr_tag_analysis') }}
WHERE (
    -- Issues Only pattern should have only issue references
    (reference_pattern = 'Issues Only' AND (total_issue_references = 0 OR total_mr_references > 0))
    OR
    -- MRs Only pattern should have only MR references  
    (reference_pattern = 'MRs Only' AND (total_mr_references = 0 OR total_issue_references > 0))
    OR
    -- Mixed pattern should have both types
    (reference_pattern = 'Mixed (Issues + MRs)' AND (total_issue_references = 0 OR total_mr_references = 0))
)

UNION ALL

-- Test 4: Ensure engineering involvement type is consistent with flags
SELECT 
    dim_support_ticket_id,
    is_engineering_involved,
    total_references,
    engineering_involvement_type
FROM {{ ref('rpt_zendesk_tickets_issue_mr_tag_analysis') }}
WHERE (
    -- Engineering + GitLab References should have both flags true
    (engineering_involvement_type = 'Engineering + GitLab References' 
     AND (is_engineering_involved = FALSE OR total_references = 0))
    OR
    -- Engineering Only should have engineering flag but no references
    (engineering_involvement_type = 'Engineering Only' 
     AND (is_engineering_involved = FALSE OR total_references > 0))
    OR
    -- GitLab References Only should have references but no engineering flag
    (engineering_involvement_type = 'GitLab References Only' 
     AND (is_engineering_involved = TRUE OR total_references = 0))
    OR
    -- Neither should have no engineering flag and no references
    (engineering_involvement_type = 'Neither' 
     AND (is_engineering_involved = TRUE OR total_references > 0))
)

UNION ALL

-- Test 5: Ensure ARR segment is consistent with total_arr values
SELECT 
    dim_support_ticket_id,
    total_arr,
    arr_segment
FROM {{ ref('rpt_zendesk_tickets_issue_mr_tag_analysis') }}
WHERE (
    (arr_segment = 'Large (100K+)' AND (total_arr IS NULL OR total_arr < 100000))
    OR
    (arr_segment = 'Mid-Market (50K-100K)' AND (total_arr IS NULL OR total_arr < 50000 OR total_arr >= 100000))
    OR
    (arr_segment = 'SMB (10K-50K)' AND (total_arr IS NULL OR total_arr < 10000 OR total_arr >= 50000))
    OR
    (arr_segment = 'Small (<10K)' AND (total_arr IS NULL OR total_arr >= 10000))
    OR
    (arr_segment = 'No ARR' AND total_arr IS NOT NULL AND total_arr > 0)
)

UNION ALL

-- Test 6: Ensure date consistency between ticket and referenced issues/MRs
SELECT 
    dim_support_ticket_id,
    ticket_created_at,
    earliest_issue_created_at,
    earliest_mr_created_at
FROM {{ ref('rpt_zendesk_tickets_issue_mr_tag_analysis') }}
WHERE (
    -- Issue creation should not be significantly after ticket creation (allowing some tolerance)
    (earliest_issue_created_at IS NOT NULL 
     AND earliest_issue_created_at > ticket_created_at + INTERVAL '1 year')
    OR
    -- MR creation should not be significantly after ticket creation (allowing some tolerance)
    (earliest_mr_created_at IS NOT NULL 
     AND earliest_mr_created_at > ticket_created_at + INTERVAL '1 year')
)

UNION ALL

-- Test 7: Ensure primary product fields are consistent with full lists
SELECT 
    dim_support_ticket_id,
    product_groups,
    primary_product_group,
    product_sections,
    primary_product_section
FROM {{ ref('rpt_zendesk_tickets_issue_mr_tag_analysis') }}
WHERE (
    -- Primary product group should be first in the list (if list exists)
    (product_groups IS NOT NULL 
     AND primary_product_group IS NOT NULL
     AND NOT STARTSWITH(product_groups, primary_product_group))
    OR
    -- Primary product section should be first in the list (if list exists)
    (product_sections IS NOT NULL 
     AND primary_product_section IS NOT NULL
     AND NOT STARTSWITH(product_sections, primary_product_section))
    OR
    -- If no product groups, primary should be null
    (product_groups IS NULL AND primary_product_group IS NOT NULL)
    OR
    -- If no product sections, primary should be null
    (product_sections IS NULL AND primary_product_section IS NOT NULL)
)