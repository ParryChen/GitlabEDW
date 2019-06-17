{{ config({ "schema": "sensitive" }) }}

with source as (

    SELECT *
    FROM {{ source('bamboohr', 'employmentstatus') }}
    ORDER BY uploaded_at DESC
    LIMIT 1

), intermediate as (

      SELECT d.value as data_by_row
      FROM source,
      LATERAL FLATTEN(INPUT => parse_json(jsontext), outer => true) d

), renamed as (

      SELECT data_by_row:id::bigint as status_id,
            data_by_row:employeeId::bigint as employee_id,
            data_by_row:date::date as effective_date,
            data_by_row:employmentStatus::varchar as employment_status,
            data_by_row:terminationTypeId::string as termination_type
      FROM intermediate

)

SELECT *
FROM renamed
