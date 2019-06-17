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

      SELECT data_by_row:comment::varchar as comment,
            data_by_row:employeeId::bigint as employee_id,
            data_by_row:exempt::varchar as exempt,
            data_by_row:id::bigint as id,
            data_by_row:paidPer::varchar as paid_per,
            data_by_row:paySchedule::varchar as pay_schedule,
            data_by_row:startDate::date as start_date,
            data_by_row:type::varchar as type_,
            data_by_row:reason::varchar as reason
      FROM intermediate

)

SELECT *
FROM renamed
