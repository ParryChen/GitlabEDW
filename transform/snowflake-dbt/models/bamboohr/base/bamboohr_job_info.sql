{{ config({ "schema": "sensitive" }) }}

with source as (

    SELECT *
    FROM {{ source('bamboohr', 'jobinfo') }}
    ORDER BY uploaded_at DESC
    LIMIT 1

), intermediate as (

      SELECT d.value as data_by_row
      FROM source,
      LATERAL FLATTEN(INPUT => parse_json(jsontext), outer => true) d

), renamed as (

      SELECT data_by_row:id::bigint as job_id,
             data_by_row:employeeId::bigint as employee_id,
             data_by_row:jobTitle::varchar as job_title,
             data_by_row:date::date as effective_date,
             data_by_row:department::varchar as department,
             data_by_row:division::varchar as division,
             data_by_row:location::varchar as entity,
             data_by_row:reportsTo::varchar as reports_to
      FROM intermediate

)

SELECT *
FROM renamed
