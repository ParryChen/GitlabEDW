{{ config({ "schema": "sensitive" }) }}

with source as (

    SELECT *
    FROM {{ source('bamboohr', 'custombonus') }}
    ORDER BY uploaded_at DESC
    LIMIT 1

), intermediate as (

      SELECT d.value as data_by_row
      FROM source,
      LATERAL FLATTEN(INPUT => parse_json(jsontext), outer => true) d

), unnest_again as (

      SELECT d.value as data_by_row
      FROM intermediate,
      LATERAL FLATTEN(INPUT => parse_json(data_by_row), outer => true) d

), renamed as (

      SELECT
           data_by_row:id::bigint as bonus_id,
           data_by_row:employeeId::bigint as employee_id,
           data_by_row:customBonustype::varchar as bonus_type,
           data_by_row:customBonusamount::float as bonus_amount,
           data_by_row:customBonusdate::date as bonus_date
      FROM unnest_again

)

SELECT *
FROM renamed
