with base_accounts as (
    SELECT *
    FROM {{ref('netsuite_fivetran_accounts')}}
    WHERE account_number IS NOT NULL
)

SELECT a.*,
       b.account_number AS parent_account_number,
       CASE
         WHEN parent_account_number IS NOT NULL
           THEN parent_account_number::text || ' : ' || a.account_number::text
       ELSE
           a.account_number::text
       END AS unique_account_number,

       CASE
         WHEN parent_account_number IS NOT NULL
           THEN parent_account_number
       ELSE
           a.account_number
       END AS ultimate_account_number


FROM base_accounts AS a
  LEFT JOIN base_accounts AS b
    ON a.parent_account_id = b.account_id