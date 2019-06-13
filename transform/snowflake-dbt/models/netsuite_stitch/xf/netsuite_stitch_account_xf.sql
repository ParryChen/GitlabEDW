with base_accounts as (
    SELECT *
    FROM {{ref('netsuite_stitch_account')}}
    WHERE ACCOUNT_NUMBER IS NOT NULL
)

SELECT a.*,
       b.account_number as parent_account_number,
       CASE
         WHEN parent_account_number IS NOT NULL
           THEN parent_account_number::text || ' : ' || a.account_number::text
       ELSE
           a.account_number::text
       END as unique_account_number,

       CASE
         WHEN parent_account_number IS NOT NULL
           THEN parent_account_number
       ELSE
           a.account_number
       END as ultimate_account_number


FROM base_accounts as a
  LEFT JOIN base_accounts as b
    ON a.parent_id = b.account_id