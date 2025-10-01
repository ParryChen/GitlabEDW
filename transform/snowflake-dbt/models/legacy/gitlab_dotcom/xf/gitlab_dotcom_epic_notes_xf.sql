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

), 

notes AS (
  SELECT *
  FROM {{ ref('gitlab_dotcom_notes') }}
  {% if is_incremental() %}
    WHERE updated_at >= (SELECT MAX(updated_at) FROM {{this}})
  {% endif %}
),

base AS (

    -- Get Epic notes from both legacy Epic notes and work item Issue notes
    SELECT *
    FROM notes
    WHERE noteable_type = 'Epic'
    
    UNION ALL
    
    -- Include Epic notes stored as Issue notes (work items)
    SELECT 
      notes.*
    FROM notes
    INNER JOIN epic_issue_mapping
      ON notes.noteable_type = 'Issue'
      AND notes.noteable_id = epic_issue_mapping.issue_id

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
