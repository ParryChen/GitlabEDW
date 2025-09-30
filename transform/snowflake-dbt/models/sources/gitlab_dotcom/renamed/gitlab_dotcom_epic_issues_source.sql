WITH legacy_epic_issues AS (

  SELECT *
  FROM {{ ref('gitlab_dotcom_epic_issues_dedupe_source') }}
  
), work_item_epic_issues AS (

  -- Epic-Issue relationships from work item parent links
  -- where parent is an Epic work item and child is an Issue
  SELECT
    work_item_parent_links.id::NUMBER                    AS epic_issues_relation_id,
    epic_mapping.epic_id::NUMBER                         AS epic_id,
    work_item_parent_links.work_item_id::NUMBER          AS issue_id,
    work_item_parent_links.relative_position::NUMBER     AS epic_issue_relative_position
  FROM {{ ref('gitlab_dotcom_work_item_parent_links_dedupe_source') }} work_item_parent_links
  -- Join to get the epic_id from the parent work item
  INNER JOIN (
    SELECT 
      epic_id,
      issue_id
    FROM {{ ref('gitlab_dotcom_epics_source') }}
    WHERE issue_id IS NOT NULL
  ) epic_mapping
    ON work_item_parent_links.work_item_parent_id = epic_mapping.issue_id
  -- Ensure the child is actually an Issue (not another Epic)
  INNER JOIN {{ ref('gitlab_dotcom_issues_source') }} child_issues
    ON work_item_parent_links.work_item_id = child_issues.issue_id
  INNER JOIN {{ ref('gitlab_dotcom_work_item_type_source') }} child_type
    ON child_issues.work_item_type_id = child_type.work_item_type_id
  WHERE child_type.work_item_type_name = 'Issue'

), combined_epic_issues AS (

  -- Combine legacy epic-issue relationships with work item relationships
  SELECT
    epic_issues_relation_id,
    epic_id,
    issue_id,
    epic_issue_relative_position
  FROM legacy_epic_issues
  
  UNION ALL
  
  SELECT
    epic_issues_relation_id,
    epic_id,
    issue_id,
    epic_issue_relative_position
  FROM work_item_epic_issues
  -- Avoid duplicates where both legacy and work item relationships exist
  WHERE (epic_id, issue_id) NOT IN (
    SELECT epic_id, issue_id FROM legacy_epic_issues
  )

), renamed AS (

    SELECT
      epic_issues_relation_id,
      epic_id,
      issue_id,
      epic_issue_relative_position
    FROM combined_epic_issues

)

SELECT *
FROM renamed
