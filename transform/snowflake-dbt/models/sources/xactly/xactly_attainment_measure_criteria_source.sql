WITH source AS (

    SELECT *
    FROM {{ source('xactly', 'attainment_measure_criteria') }}

), renamed AS (

    SELECT

      id::NUMBER                                            AS attainment_measure_criteria_id,
      attainment_measure_id::NUMBER                         AS attainment_measure_id,
      created_by_id::NUMBER                                 AS created_by_id,
      created_date::TIMESTAMP_TZ                            AS created_date,
      criteria_id::NUMBER                                   AS criteria_id,
      history_uuid::VARCHAR                                 AS history_uuid,
      CASE WHEN is_active = 1 THEN TRUE ELSE FALSE END      AS is_active,
      modified_by_id::NUMBER                                AS modified_by_id,
      modified_date::TIMESTAMP_TZ                           AS modified_date,
      name::VARCHAR                                         AS name,
      type::VARCHAR                                         AS type,
      _fivetran_synced                                      AS extracted_at,
      _fivetran_deleted                                     AS is_deleted

    FROM source

)

SELECT *
FROM renamed
WHERE (_fivetran_deleted IS NULL OR _fivetran_deleted = FALSE)