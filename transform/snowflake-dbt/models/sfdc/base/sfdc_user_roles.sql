with base as (

    SELECT * 
    FROM {{ source('salesforce', 'userrole') }}

)

SELECT *
FROM base