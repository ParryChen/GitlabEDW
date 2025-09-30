-- Epic data is now sourced from the issues table as work items
-- Epics are identified by work_item_type_id = 8 (Epic type)
WITH work_item_epics AS (

  SELECT
    gitlab_dotcom_issues_source.issue_id                AS epic_id,
    gitlab_dotcom_issues_source.project_id              AS group_id,  -- For epics, project_id maps to group_id
    gitlab_dotcom_issues_source.author_id               AS author_id,
    NULL::NUMBER                                         AS assignee_id,  -- Assignee handling may differ for work items
    gitlab_dotcom_issues_source.issue_iid               AS epic_internal_id,
    gitlab_dotcom_issues_source.updated_by_id           AS updated_by_id,
    gitlab_dotcom_issues_source.last_edited_by_id       AS last_edited_by_id,
    gitlab_dotcom_issues_source.lock_version            AS lock_version,
    -- Epic date handling: prioritize work item dates, fallback to issue dates, then legacy logic
    CASE
      WHEN work_item_dates.start_date_is_fixed = TRUE THEN work_item_dates.start_date_fixed
      WHEN work_item_dates.start_date IS NOT NULL THEN work_item_dates.start_date
      ELSE gitlab_dotcom_issues_source.created_at::DATE
    END                                                  AS epic_start_date,
    CASE
      WHEN work_item_dates.due_date_is_fixed = TRUE THEN work_item_dates.due_date_fixed
      WHEN work_item_dates.due_date IS NOT NULL THEN work_item_dates.due_date
      ELSE gitlab_dotcom_issues_source.due_date
    END                                                  AS epic_end_date,
    gitlab_dotcom_issues_source.issue_last_edited_at    AS epic_last_edited_at,
    gitlab_dotcom_issues_source.created_at              AS created_at,
    gitlab_dotcom_issues_source.updated_at              AS updated_at,
    gitlab_dotcom_issues_source.issue_closed_at         AS closed_at,
    gitlab_dotcom_issues_source.issue_state_id          AS state_id,
    parent_links.work_item_parent_id                     AS parent_id,  -- Get parent from work_item_parent_links
    gitlab_dotcom_issues_source.relative_position       AS relative_position,
    work_item_dates.start_date_sourcing_work_item_id     AS start_date_sourcing_epic_id,  -- Map work item sourcing to epic sourcing
    gitlab_dotcom_issues_source.is_confidential         AS is_confidential,
    gitlab_dotcom_issues_source.issue_id                AS issue_id,
    parent_links.id                                      AS work_item_parent_link_id,
    gitlab_dotcom_issues_source.issue_state             AS state,
    LENGTH(gitlab_dotcom_issues_source.issue_title)     AS epic_title_length,
    LENGTH(gitlab_dotcom_issues_source.issue_description) AS epic_description_length,
    gitlab_dotcom_issues_source.issue_title             AS epic_title,
    gitlab_dotcom_issues_source.issue_description       AS epic_description
  FROM {{ ref('gitlab_dotcom_issues_source') }}
  LEFT JOIN {{ ref('gitlab_dotcom_work_item_type_source') }}
    ON gitlab_dotcom_issues_source.work_item_type_id = gitlab_dotcom_work_item_type_source.work_item_type_id
  LEFT JOIN {{ ref('gitlab_dotcom_work_item_dates_sources_source') }} work_item_dates
    ON gitlab_dotcom_issues_source.issue_id = work_item_dates.issue_id
  LEFT JOIN {{ ref('gitlab_dotcom_work_item_parent_links_dedupe_source') }} parent_links
    ON gitlab_dotcom_issues_source.issue_id = parent_links.work_item_id
  WHERE gitlab_dotcom_work_item_type_source.work_item_type_name = 'Epic'

),

-- Legacy epic data for backwards compatibility during transition
legacy_epics AS (

  SELECT
    id::NUMBER                          AS epic_id,
    group_id::NUMBER                    AS group_id,
    author_id::NUMBER                   AS author_id,
    assignee_id::NUMBER                 AS assignee_id,
    iid::NUMBER                         AS epic_internal_id,
    updated_by_id::NUMBER               AS updated_by_id,
    last_edited_by_id::NUMBER           AS last_edited_by_id,
    lock_version::NUMBER                AS lock_version,
    start_date::DATE                    AS epic_start_date,
    end_date::DATE                      AS epic_end_date,
    last_edited_at::TIMESTAMP           AS epic_last_edited_at,
    created_at::TIMESTAMP               AS created_at,
    updated_at::TIMESTAMP               AS updated_at,
    closed_at::TIMESTAMP                AS closed_at,
    state_id::NUMBER                    AS state_id,
    parent_id::NUMBER                   AS parent_id,
    relative_position::NUMBER           AS relative_position,
    start_date_sourcing_epic_id::NUMBER AS start_date_sourcing_epic_id,
    confidential::BOOLEAN               AS is_confidential,
    issue_id::NUMBER                    AS issue_id,
    work_item_parent_link_id::NUMBER    AS work_item_parent_link_id,
    {{ map_state_id('state_id') }}      AS state,
    LENGTH(title)::NUMBER               AS epic_title_length,
    LENGTH(description)::NUMBER         AS epic_description_length,
    title::VARCHAR                      AS epic_title,
    description::VARCHAR                AS epic_description
  FROM {{ ref('gitlab_dotcom_epics_dedupe_source') }}
  -- Only include legacy epics that don't have corresponding work items
  WHERE issue_id IS NULL OR issue_id NOT IN (
    SELECT issue_id FROM work_item_epics WHERE issue_id IS NOT NULL
  )

),

-- Combine work item epics with legacy epics, prioritizing work item data
combined_epics AS (

  SELECT * FROM work_item_epics
  
  UNION ALL
  
  SELECT * FROM legacy_epics

)

SELECT *
FROM combined_epics
