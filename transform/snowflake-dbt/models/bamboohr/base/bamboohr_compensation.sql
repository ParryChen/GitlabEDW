{{ config({ "schema": "sensitive" }) }}

with source as (

    SELECT *
    FROM {{ source('bamboohr', 'compensation') }}
    ORDER BY uploaded_at DESC
    LIMIT 1

), intermediate as (

      SELECT d.value as data_by_row
      FROM source,
      LATERAL FLATTEN(INPUT => parse_json(jsontext), outer => true) d

), renamed as (

      SELECT
            data_by_row:id::bigint as compensation_update_id,
            data_by_row:employeeId::bigint as employee_id,
            data_by_row:startDate::date as effective_date,
            data_by_row:type::varchar as compensation_type,
            data_by_row:reason::varchar as compensation_change_reason
      FROM intermediate

)

SELECT *
FROM renamed
