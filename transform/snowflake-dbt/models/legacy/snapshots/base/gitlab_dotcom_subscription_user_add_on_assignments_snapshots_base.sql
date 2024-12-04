WITH source AS (

    SELECT *
    FROM {{ source('snapshots', 'gitlab_dotcom_subscription_user_add_on_assignments_snapshots') }}
    
), renamed as (

  SELECT
    id                                        AS id,
    add_on_purchase_id                        AS add_on_purchase_id,
    user_id                                   AS user_id,
    created_at                                AS created_at,
    updated_at                                AS updated_at,
    pgp_is_deleted                            AS pgp_is_deleted,
    pgp_is_deleted_updated_at                 AS pgp_is_deleted_updated_at,
    dbt_valid_from::TIMESTAMP                 AS valid_from,
    dbt_valid_to::TIMESTAMP                   AS valid_to
  FROM source
    
)

SELECT *
FROM renamed
