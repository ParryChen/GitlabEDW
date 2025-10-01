
WITH source AS (
  SELECT *
  FROM {{ ref('gitlab_dotcom_work_item_parent_links_dedupe_source') }}
),

renamed AS (

SELECT 
  id::NUMBER                   AS work_item_id,
  work_item_parent_id::NUMBER  AS work_item_parent_id,
  updated_at::TIMESTAMP        AS updated_at,
  _uploaded_at::INT::TIMESTAMP AS _uploaded_at 
FROM source

)

SELECT *
FROM renamed
