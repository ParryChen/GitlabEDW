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

      SELECT data_by_row:id::bigint as id,
            data_by_row:employeeId::integer as employee_id,
            data_by_row:date::date as date_updated,
            data_by_row:employmentStatus::varchar as employment_status,
            data_by_row:terminationTypeId::string as termination_type_id,
            data_by_row:terminationReasonId::varchar as termination_reason,
            data_by_row:terminationRehireId::varchar as termination_eligible_for_rehire
      FROM intermediate

)

SELECT *
FROM renamed
