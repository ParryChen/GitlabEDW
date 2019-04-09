{{ config(schema='analytics') }}

with users as (

    SELECT * FROM {{ref('sfdc_users')}}

), user_role as (

    SELECT * FROM {{ref('sfdc_user_roles')}}

)

SELECT
  users.name as name,
  users.department as department,
  users.title as title,
  users.team__c AS team,
  users.email as email,
  users.id as id,
  manager.name   AS manager_name,
  manager.id     AS manager_id,
  user_role.name    AS role_name,
  users.isactive AS is_active,
  (users.title || ';' || users.team__c) AS employee_tags
  

FROM users
LEFT OUTER JOIN user_role 
ON users.userroleid = user_role.id
LEFT OUTER JOIN users as manager 
ON manager.id = users.managerid
