{{ config(
    tags=["product"],
    snowflake_warehouse=generate_warehouse_name('XL')
) }}

{{ config({
    "materialized": "incremental",
    "unique_key": "dim_note_id",
    "on_schema_change": "sync_all_columns"
    })
}}

{{ simple_cte([
    ('dim_date', 'prep_date'),
    ('dim_namespace_plan_hist', 'prep_namespace_plan_hist'),
    ('plans', 'gitlab_dotcom_plans_source'),
    ('prep_project', 'prep_project'),
    ('dim_epic', 'prep_epic'),
    ('dim_namespace', 'prep_namespace'),
    ('gitlab_dotcom_system_note_metadata_source', 'gitlab_dotcom_system_note_metadata_source')
]) }}

, gitlab_dotcom_notes_source AS (

    SELECT *
    FROM {{ ref('gitlab_dotcom_notes_source') }}
    {% if is_incremental() %}

    WHERE updated_at > (SELECT MAX(updated_at) FROM {{this}})

    {% endif %}

), 

epic_bridge AS (
  SELECT *
  FROM {{ ref('bdg_epic_legacy_epic') }}
),

notable_id_correction AS (
  SELECT 
    gitlab_dotcom_notes_source.*,
    IFF(epics.epic_id IS NOT NULL, epics.epic_id, gitlab_dotcom_notes_source.noteable_id) AS _noteable_id,
    IFF(issues.epic_id IS NOT NULL, 'Epic', gitlab_dotcom_notes_source.noteable_type) AS _noteable_type
  FROM gitlab_dotcom_notes_source
  LEFT JOIN epic_bridge AS issues
    ON gitlab_dotcom_notes_source.noteable_id = issues.epic_id
    AND gitlab_dotcom_notes_source.noteable_type = 'Issue'
  LEFT JOIN epic_bridge AS epics 
  ON gitlab_dotcom_notes_source.noteable_id = epics.legacy_epic_id
    AND gitlab_dotcom_notes_source.noteable_type = 'Epic'
),

joined AS (

    SELECT
      notable_id_correction.note_id                                            AS dim_note_id,
      notable_id_correction.note_author_id                                     AS author_id,
      notable_id_correction.project_id                                    AS dim_project_id,
      IFNULL(prep_project.ultimate_parent_namespace_id::NUMBER,
              dim_namespace.ultimate_parent_namespace_id::NUMBER)                             AS ultimate_parent_namespace_id,
      notable_id_correction._noteable_id AS noteable_id,
      dim_date.date_id::NUMBER                                                                AS created_date_id,
      IFNULL(dim_namespace_plan_hist.dim_plan_id, 34)::NUMBER                                 AS dim_plan_id,
      notable_id_correction._noteable_type AS noteable_type,
      notable_id_correction.created_at                                 AS created_at,
      notable_id_correction.updated_at                                AS updated_at,
      notable_id_correction.note                                         AS note,
      notable_id_correction.attachment                                   AS attachment,
      notable_id_correction.line_code                                    AS line_code,
      notable_id_correction.commit_id                                    AS commit_id,
      notable_id_correction.system                                       AS is_system_note,
      notable_id_correction.note_updated_by_id                                 AS note_updated_by_id,
      notable_id_correction.position                                     AS position_number,
      notable_id_correction.original_position                            AS original_position,
      notable_id_correction.resolved_at                                AS resolved_at,
      notable_id_correction.resolved_by_id                                AS resolved_by_id,
      notable_id_correction.discussion_id                                AS discussion_id,
      notable_id_correction.cached_markdown_version                       AS cached_markdown_version,
      notable_id_correction.resolved_by_push                             AS resolved_by_push,
      gitlab_dotcom_system_note_metadata_source.action_type                          AS action_type,
      notable_id_correction.is_deleted                               AS is_deleted,
      notable_id_correction.is_deleted_updated_at                  AS is_deleted_updated_at
    FROM notable_id_correction
    LEFT JOIN prep_project 
      ON notable_id_correction.project_id = prep_project.dim_project_id
    LEFT JOIN dim_epic 
      ON notable_id_correction._noteable_id = dim_epic.epic_id
    LEFT JOIN dim_namespace
        ON dim_epic.dim_namespace_sk = dim_namespace.dim_namespace_sk
    LEFT JOIN dim_namespace_plan_hist ON prep_project.ultimate_parent_namespace_id = dim_namespace_plan_hist.dim_namespace_id
        AND notable_id_correction.created_at >= dim_namespace_plan_hist.valid_from
        AND notable_id_correction.created_at < COALESCE(dim_namespace_plan_hist.valid_to, '2099-01-01')
    INNER JOIN dim_date ON TO_DATE(notable_id_correction.created_at) = dim_date.date_day
    LEFT JOIN gitlab_dotcom_system_note_metadata_source
      ON notable_id_correction.note_id = gitlab_dotcom_system_note_metadata_source.note_id

)

{{ dbt_audit(
    cte_ref="joined",
    created_by="@mpeychet_",
    updated_by="@utkarsh060",
    created_date="2021-06-22",
    updated_date="2024-07-09"
) }}
