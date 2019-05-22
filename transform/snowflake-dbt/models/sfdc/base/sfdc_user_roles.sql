with base as (

    SELECT * 
    FROM {{ source('salesforce_stitch', 'userrole') }}


)

SELECT *
FROM base