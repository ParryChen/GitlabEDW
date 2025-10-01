{{ config(
    tags=["product"],
    snowflake_warehouse=generate_warehouse_name('XL')
) }}

{{ config({
    "materialized": "incremental",
    "unique_key": "dim_epic_sk",
    "on_schema_change": "sync_all_columns"
    })
}}

{{ simple_cte([
    ('prep_date', 'prep_date'),
    ('prep_namespace_plan_hist', 'prep_namespace_plan_hist'),
    ('plans', 'gitlab_dotcom_plans_source'),
    ('gitlab_dotcom_routes_source', 'gitlab_dotcom_routes_source'),
    ('prep_label_links', 'prep_label_links'),
    ('prep_labels', 'prep_labels'),
    ('gitlab_dotcom_award_emoji_source', 'gitlab_dotcom_award_emoji_source'),
    ('prep_user', 'prep_user'),
    ('prep_gitlab_dotcom_plan', 'prep_gitlab_dotcom_plan')
]) }}

,  namespace_prep AS (

    SELECT *
    FROM {{ ref('prep_namespace') }}
    WHERE is_currently_valid = TRUE

), gitlab_dotcom_epics_source AS (

    SELECT *
    FROM {{ ref('gitlab_dotcom_epics_source') }}
    {% if is_incremental() %}

    WHERE updated_at >= (SELECT MAX(updated_at) FROM {{this}})

    {% endif %}

), epic_issue_mapping AS (

    -- Get mapping between legacy epic IDs and their corresponding issue IDs
    SELECT 
      epic_id,
      issue_id
    FROM gitlab_dotcom_epics_source
    WHERE issue_id IS NOT NULL

), upvote_count AS (

    -- Get Epic award emoji from both legacy Epic awards and work item Issue awards
    SELECT
      awardable_id                                        AS epic_id,
      SUM(IFF(award_emoji_name LIKE 'thumbsup%', 1, 0))   AS thumbsups_count,
      SUM(IFF(award_emoji_name LIKE 'thumbsdown%', 1, 0)) AS thumbsdowns_count,
      thumbsups_count - thumbsdowns_count                 AS upvote_count
    FROM gitlab_dotcom_award_emoji_source
    WHERE awardable_type = 'Epic'
    GROUP BY 1
    
    UNION ALL
    
    -- Include Epic award emoji stored as Issue awards (work items)
    SELECT
      epic_issue_mapping.epic_id,
      SUM(IFF(gitlab_dotcom_award_emoji_source.award_emoji_name LIKE 'thumbsup%', 1, 0))   AS thumbsups_count,
      SUM(IFF(gitlab_dotcom_award_emoji_source.award_emoji_name LIKE 'thumbsdown%', 1, 0)) AS thumbsdowns_count,
      thumbsups_count - thumbsdowns_count                 AS upvote_count
    FROM gitlab_dotcom_award_emoji_source
    INNER JOIN epic_issue_mapping
      ON gitlab_dotcom_award_emoji_source.awardable_type = 'Issue'
      AND gitlab_dotcom_award_emoji_source.awardable_id = epic_issue_mapping.issue_id
    GROUP BY 1

), upvote_count_combined AS (

    -- Combine and sum upvotes from both sources, avoiding duplicates
    SELECT
      epic_id,
      SUM(thumbsups_count) AS thumbsups_count,
      SUM(thumbsdowns_count) AS thumbsdowns_count,
      SUM(upvote_count) AS upvote_count
    FROM upvote_count
    GROUP BY 1

), agg_labels AS (

    SELECT
      prep_label_links.epic_id                                                                      AS epic_id,
      ARRAY_AGG(LOWER(prep_labels.label_title)) WITHIN GROUP (ORDER BY prep_labels.label_title ASC) AS labels
    FROM prep_label_links
    LEFT JOIN prep_labels
      ON prep_label_links.dim_label_id = prep_labels.dim_label_id
    WHERE prep_label_links.epic_id IS NOT NULL
    GROUP BY 1

), joined AS (

    SELECT
      -- surrogate key
      {{ dbt_utils.generate_surrogate_key(['gitlab_dotcom_epics_source.epic_id']) }}                AS dim_epic_sk,

      -- natural key
      gitlab_dotcom_epics_source.epic_id::NUMBER                                           AS epic_id,

      -- legacy natural_key to be deprecated during change management plan
      gitlab_dotcom_epics_source.epic_id::NUMBER                                           AS dim_epic_id,

      -- degenerate dimension keys
      namespace_prep.dim_namespace_sk                                                        AS dim_namespace_sk,
      namespace_prep.ultimate_parent_namespace_id::NUMBER                                    AS ultimate_parent_namespace_id,
      prep_date.date_id::NUMBER                                                              AS dim_created_date_id,
      prep_gitlab_dotcom_plan.dim_plan_sk                                                    AS dim_plan_sk_at_creation,
      prep_gitlab_dotcom_plan.dim_plan_id                                                    AS dim_plan_id_at_creation,
      author.dim_user_sk                                                                     AS dim_user_author_sk,
      assignee.dim_user_sk                                                                   AS dim_user_assignee_sk,
      updated_by.dim_user_sk                                                                 AS dim_user_updated_by_sk,
      last_edited_by.dim_user_sk                                                             AS dim_user_last_edited_by_sk,
      gitlab_dotcom_epics_source.author_id,


      -- attributes
      gitlab_dotcom_epics_source.epic_internal_id::NUMBER                                    AS epic_internal_id,
      gitlab_dotcom_epics_source.lock_version::NUMBER                                        AS lock_version,
      gitlab_dotcom_epics_source.epic_start_date::DATE                                       AS epic_start_date,
      gitlab_dotcom_epics_source.epic_end_date::DATE                                         AS epic_end_date,
      gitlab_dotcom_epics_source.epic_last_edited_at::TIMESTAMP                              AS epic_last_edited_at,
      gitlab_dotcom_epics_source.created_at::TIMESTAMP                                       AS created_at,
      gitlab_dotcom_epics_source.updated_at::TIMESTAMP                                       AS updated_at,
      IFF(namespace_prep.visibility_level = 'private',
        'private - masked',
        gitlab_dotcom_epics_source.epic_title::VARCHAR)                                      AS epic_title,
      IFF(namespace_prep.visibility_level = 'private',
        'private - masked',
        gitlab_dotcom_epics_source.epic_description::VARCHAR)                                AS epic_description,
      gitlab_dotcom_epics_source.closed_at::TIMESTAMP                                        AS closed_at,
      gitlab_dotcom_epics_source.state_id::NUMBER                                            AS state_id,
      gitlab_dotcom_epics_source.parent_id::NUMBER                                           AS parent_id,
      gitlab_dotcom_epics_source.relative_position::NUMBER                                   AS relative_position,
      gitlab_dotcom_epics_source.start_date_sourcing_epic_id::NUMBER                         AS start_date_sourcing_epic_id,
      gitlab_dotcom_epics_source.is_confidential::BOOLEAN                                    AS is_confidential,
      namespace_prep.namespace_is_internal                                                   AS is_internal_epic,
      gitlab_dotcom_epics_source.state                                                       AS epic_state,
      gitlab_dotcom_epics_source.epic_title_length::NUMBER                                   AS epic_title_length,
      gitlab_dotcom_epics_source.epic_description_length::NUMBER                             AS epic_description_length,
      IFF(namespace_prep.visibility_level = 'private',
        'private - masked',
        'https://gitlab.com/groups/' || gitlab_dotcom_routes_source.path || '/-/epics/' || gitlab_dotcom_epics_source.epic_internal_id)
                                                                                             AS epic_url,
      IFF(namespace_prep.visibility_level = 'private',
        ARRAY_CONSTRUCT('private - masked'),
        agg_labels.labels)                                                                   AS labels,
      IFNULL(upvote_count_combined.upvote_count, 0)                                          AS upvote_count
    FROM gitlab_dotcom_epics_source
    LEFT JOIN namespace_prep
      ON gitlab_dotcom_epics_source.group_id = namespace_prep.namespace_id
    LEFT JOIN prep_namespace_plan_hist
      ON namespace_prep.ultimate_parent_namespace_id = prep_namespace_plan_hist.dim_namespace_id
        AND gitlab_dotcom_epics_source.created_at >= prep_namespace_plan_hist.valid_from
        AND gitlab_dotcom_epics_source.created_at < COALESCE(prep_namespace_plan_hist.valid_to, '2099-01-01')
    LEFT JOIN prep_date
        ON TO_DATE(gitlab_dotcom_epics_source.created_at) = prep_date.date_day
    LEFT JOIN gitlab_dotcom_routes_source
      ON gitlab_dotcom_routes_source.source_id = gitlab_dotcom_epics_source.group_id
        AND gitlab_dotcom_routes_source.source_type = 'Namespace'
    LEFT JOIN agg_labels
        ON agg_labels.epic_id = gitlab_dotcom_epics_source.epic_id
    LEFT JOIN upvote_count_combined
      ON upvote_count_combined.epic_id = gitlab_dotcom_epics_source.epic_id
    LEFT JOIN prep_user AS author
      ON gitlab_dotcom_epics_source.author_id = author.user_id
    LEFT JOIN prep_user AS assignee
      ON gitlab_dotcom_epics_source.assignee_id = assignee.user_id
    LEFT JOIN prep_user AS updated_by
      ON gitlab_dotcom_epics_source.updated_by_id = updated_by.user_id
    LEFT JOIN prep_user AS last_edited_by
      ON gitlab_dotcom_epics_source.last_edited_by_id = last_edited_by.user_id
    LEFT JOIN prep_gitlab_dotcom_plan
      ON IFNULL(prep_namespace_plan_hist.dim_plan_id, 34)::NUMBER = prep_gitlab_dotcom_plan.dim_plan_id


)

{{ dbt_audit(
    cte_ref="joined",
    created_by="@mpeychet_",
    updated_by="@annapiaseczna",
    created_date="2021-06-22",
    updated_date="2024-07-09"
) }}
