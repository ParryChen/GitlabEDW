-- Epic data is now sourced from the issues table as work items
-- Epics are identified by work_item_type_name = 'Epic'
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
    gitlab_dotcom_issues_source.created_at              AS epic_start_date,  -- Using created_at as start date for now
    gitlab_dotcom_issues_source.due_date                AS epic_end_date,    -- Using due_date as end date
    gitlab_dotcom_issues_source.issue_last_edited_at    AS epic_last_edited_at,
    gitlab_dotcom_issues_source.created_at              AS created_at,
    gitlab_dotcom_issues_source.updated_at              AS updated_at,
    gitlab_dotcom_issues_source.issue_closed_at         AS closed_at,
    gitlab_dotcom_issues_source.issue_state_id          AS state_id,
    NULL::NUMBER                                         AS parent_id,  -- Parent relationship may need separate handling
    gitlab_dotcom_issues_source.relative_position       AS relative_position,
    NULL::NUMBER                                         AS start_date_sourcing_epic_id,
    gitlab_dotcom_issues_source.is_confidential         AS is_confidential,
    gitlab_dotcom_issues_source.issue_id                AS issue_id,
    NULL::NUMBER                                         AS work_item_parent_link_id,
    gitlab_dotcom_issues_source.issue_state             AS state,
    LENGTH(gitlab_dotcom_issues_source.issue_title)     AS epic_title_length,
    LENGTH(gitlab_dotcom_issues_source.issue_description) AS epic_description_length,
    gitlab_dotcom_issues_source.issue_title             AS epic_title,
    gitlab_dotcom_issues_source.issue_description       AS epic_description
  FROM {{ ref('gitlab_dotcom_issues_source') }}
  LEFT JOIN {{ ref('gitlab_dotcom_work_item_type_source') }}
    ON gitlab_dotcom_issues_source.work_item_type_id = gitlab_dotcom_work_item_type_source.work_item_type_id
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

),

-- Combine work item epics with legacy epics, prioritizing work item data
combined_epics AS (

  SELECT * FROM work_item_epics
  
  UNION ALL
  
  SELECT * FROM legacy_epics
  WHERE epic_id NOT IN (SELECT epic_id FROM work_item_epics)

)

SELECT *
FROM combined_epics
