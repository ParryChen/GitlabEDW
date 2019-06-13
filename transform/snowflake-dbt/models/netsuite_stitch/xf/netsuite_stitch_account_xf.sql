with base_accounts as (
    SELECT *
    FROM {{ref('netsuite_stitch_account')}}
)

SELECT a.*,
       b.account_code as parent_account_code,
       CASE
         WHEN parent_account_code IS NOT NULL
           THEN parent_account_code::str || ' : ' || a.account_code::str
       ELSE
           a.account_code:str
       END as unique_account_code

FROM base_accounts as a
  LEFT JOIN base_accounts as b
    ON a.parent_id = b.account_id