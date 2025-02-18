SELECT department_id,
    department_full_name,
    SPLIT_PART(department_full_name,':',1) AS department,
    SPLIT_PART(department_full_name,':',2) AS subdepartment
FROM {{ source('netsuite', 'netsuite_departments_source')}}