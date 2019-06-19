{{ config({ "schema": "sensitive" }) }}

with source as (

    SELECT *
    FROM {{ source('sheetload', 'employee_location_factor') }}
    WHERE "Employee_ID" NOT LIKE '%Not In Comp Calc%'

), renamed as (

    SELECT
         nullif("Employee_ID",'')::bigint as bamboo_employee_id,
         nullif("Location_Factor",'')::float as location_factor,
         nullif(nullif("Metrics_Adjusted_Location_Factor", ''), 'ok')::float as metrics_adjusted_location_factor
    FROM source
    WHERE bamboo_employee_id != 'Not In Comp Calc'
)

SELECT bamboo_employee_id,
       coalesce(metrics_adjusted_location_factor, location_factor) as location_factor
FROM renamed
