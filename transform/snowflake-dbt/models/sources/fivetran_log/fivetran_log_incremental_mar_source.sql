WITH source AS (
  SELECT *
  FROM {{ source('fivetran_log','incremental_mar') }}
),

renamed AS (
  SELECT
    connection_name::VARCHAR(256)        AS connection_name,
    destination_id::VARCHAR(256)         AS destination_id,
    measured_date::DATE                  AS measured_date,
    schema_name::VARCHAR(256)            AS schema_name,
    sync_type::VARCHAR(256)              AS sync_type,
    table_name::VARCHAR(256)             AS table_name,
    free_type::VARCHAR(256)              AS free_type,
    updated_at::TIMESTAMP_TZ(9)          AS updated_at,
    incremental_rows::NUMBER(38,0)       AS incremental_rows,
    _fivetran_synced::TIMESTAMP_TZ(9)    AS _fivetran_synced,
    connector_name::VARCHAR(256)         AS connector_name,
    connector_id::VARCHAR(16777216)      AS connector_id
  FROM source
)

SELECT * FROM renamed