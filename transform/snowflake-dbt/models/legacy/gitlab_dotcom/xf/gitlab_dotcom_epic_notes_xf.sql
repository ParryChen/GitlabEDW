{{ config({
    "materialized": "incremental",
    "unique_key": "note_id",
    "snowflake_warehouse": generate_warehouse_name('XL')
    })
}}


{% set fields_to_mask = ['note'] %}

-- depends_on: {{ ref('internal_gitlab_namespaces') }}

WITH epic_issue_mapping AS (

    -- Get mapping between legacy epic IDs and their corresponding issue IDs
    SELECT 
      epic_id,
      issue_id
    FROM {{ ref('gitlab_dotcom_epics_source') }}
    WHERE issue_id IS NOT NULL

), base AS (

    -- Get Epic notes from both legacy Epic notes and work item Issue notes
    SELECT *
    FROM {{ ref('gitlab_dotcom_notes') }}
    WHERE noteable_type = 'Epic'
    {% if is_incremental() %}
      AND updated_at >= (SELECT MAX(updated_at) FROM {{this}})
    {% endif %}
    
    UNION ALL
    
    -- Include Epic notes stored as Issue notes (work items)
    SELECT 
      gitlab_dotcom_notes.note_id,
      gitlab_dotcom_notes.note,
      gitlab_dotcom_notes.noteable_type,
      epic_issue_mapping.epic_id AS noteable_id,  -- Map issue_id back to epic_id
      gitlab_dotcom_notes.author_id,
      gitlab_dotcom_notes.created_at,
      gitlab_dotcom_notes.updated_at,
      gitlab_dotcom_notes.project_id,
      gitlab_dotcom_notes.attachment,
      gitlab_dotcom_notes.line_code,
      gitlab_dotcom_notes.commit_id,
      gitlab_dotcom_notes.system,
      gitlab_dotcom_notes.st_diff,
      gitlab_dotcom_notes.updated_by_id,
      gitlab_dotcom_notes.position,
      gitlab_dotcom_notes.original_position,
      gitlab_dotcom_notes.resolved_at,
      gitlab_dotcom_notes.resolved_by_id,
      gitlab_dotcom_notes.discussion_id,
      gitlab_dotcom_notes.original_discussion_id,
      gitlab_dotcom_notes.confidential,
      gitlab_dotcom_notes.last_edited_at,
      gitlab_dotcom_notes.last_edited_by_id,
      gitlab_dotcom_notes.change_position,
      gitlab_dotcom_notes.resolved_by_push,
      gitlab_dotcom_notes.review_id,
      gitlab_dotcom_notes.note_type,
      gitlab_dotcom_notes.is_deleted,
      gitlab_dotcom_notes.is_deleted_updated_at
    FROM {{ ref('gitlab_dotcom_notes') }}
    INNER JOIN epic_issue_mapping
      ON gitlab_dotcom_notes.noteable_type = 'Issue'
      AND gitlab_dotcom_notes.noteable_id = epic_issue_mapping.issue_id
    {% if is_incremental() %}
    WHERE gitlab_dotcom_notes.updated_at >= (SELECT MAX(updated_at) FROM {{this}})
    {% endif %}

)

, epics AS (

    SELECT *
    FROM {{ ref('prep_epic') }}
)

, namespaces AS (

    SELECT *
    FROM {{ ref('prep_namespace') }}
    WHERE is_currently_valid = TRUE
)

, internal_namespaces AS (

    SELECT
      namespace_id,
      dim_namespace_sk,
      ultimate_parent_namespace_id AS namespace_ultimate_parent_id,
      (ultimate_parent_namespace_id IN {{ get_internal_parent_namespaces() }}) AS namespace_is_internal
    FROM {{ ref('prep_namespace') }}
    WHERE is_currently_valid = TRUE


)

, anonymised AS (

    SELECT
      {{ dbt_utils.star(from=ref('gitlab_dotcom_notes'), except=fields_to_mask, relation_alias='base') }},
      {% for field in fields_to_mask %}
        CASE
          WHEN TRUE
            AND namespaces.visibility_level != 'public'
            AND NOT internal_namespaces.namespace_is_internal
            THEN 'confidential - masked'
          ELSE {{field}}
        END AS {{field}},
      {% endfor %}
      epics.ultimate_parent_namespace_id AS ultimate_parent_id
    FROM base
      LEFT JOIN epics
        ON base.noteable_id = epics.epic_id
      LEFT JOIN namespaces
        ON epics.dim_namespace_sk = namespaces.dim_namespace_sk
      LEFT JOIN internal_namespaces
        ON epics.dim_namespace_sk = internal_namespaces.dim_namespace_sk

)

SELECT *
FROM anonymised
