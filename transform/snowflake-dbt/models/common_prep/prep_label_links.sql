{{ config(
    tags=["product"],
    snowflake_warehouse=generate_warehouse_name('XL')
) }}

WITH gitlab_dotcom_label_links_source AS (

    SELECT *
    FROM {{ ref('gitlab_dotcom_label_links_source')}}

),

epic_bridge AS (
  SELECT *
  FROM {{ ref('bdg_epic_legacy_epic') }}
),

renamed AS (

    SELECT
      gitlab_dotcom_label_links_source.label_link_id     AS dim_label_link_id,
      -- FOREIGN KEYS
      gitlab_dotcom_label_links_source.label_id          AS dim_label_id,
      -- foreign key to different table depending on target type of label
      IFF(gitlab_dotcom_label_links_source.target_type = 'Issue' AND epic_bridge.epic_id IS NULL,
        gitlab_dotcom_label_links_source.target_id,
        NULL
      ) AS issue_id,
      CASE
        WHEN gitlab_dotcom_label_links_source.target_type = 'MergeRequest'
        THEN gitlab_dotcom_label_links_source.target_id
        ELSE NULL
      END AS merge_request_id,
      IFF(epic_bridge.epic_id IS NOT NULL,
        epic_bridge.epic_id,
        NULL
      ) AS epic_id,
      --
      gitlab_dotcom_label_links_source.target_type,
      gitlab_dotcom_label_links_source.label_link_created_at       AS label_added_at,
      gitlab_dotcom_label_links_source.label_link_updated_at       AS label_updated_at
      --

    FROM gitlab_dotcom_label_links_source
    LEFT JOIN epic_bridge
      ON (gitlab_dotcom_label_links_source.target_id = epic_bridge.epic_id
      AND gitlab_dotcom_label_links_source.target_type = 'Issue')
      OR (gitlab_dotcom_label_links_source.target_id = epic_bridge.legacy_epic_id
      AND gitlab_dotcom_label_links_source.target_type = 'Epic')

    -- exclude broken links (deleted labels)
    WHERE gitlab_dotcom_label_links_source.label_id IS NOT NULL
    -- only include currently active labels to avoid duplicate label_link_ids
      AND is_currently_valid = TRUE


)

{{ dbt_audit(
    cte_ref="renamed",
    created_by="@dtownsend",
    updated_by="@michellecooper",
    created_date="2021-08-04",
    updated_date="2023-10-30"
) }}
