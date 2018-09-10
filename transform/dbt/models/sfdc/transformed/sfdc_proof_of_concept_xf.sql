WITH sfdc_poc AS (

  SELECT * FROM {{ ref('sfdc_proof_of_concept') }}

), sfdc_account AS (

  SELECT * FROM {{ ref('sfdc_account') }}

), sfdc_opportunity AS (

    SELECT * FROM {{ref('sfdc_opportunity')}}

), sfdc_users AS (

    SELECT * FROM {{ref('users')}}

)

  SELECT
      sfdc_poc.*,
      owner.name as poc_owner_name,
      solarch.name as solution_architect_name,
      tam.name as technical_account_manager_name

  FROM sfdc_poc
  LEFT JOIN sfdc_users owner ON sfdc_poc.poc_owner_id = sfdc_users.id
  LEFT JOIN sfdc_users solarch ON sfdc_poc.solutions_architect_id = sfdc_users.id
  LEFT JOIN sfdc_users tam ON sfdc_poc.technical_account_manager_id = sfdc_users.id