{{ config({
    "schema": "analytics",
    "post-hook": "grant select on {{this}} to role reporter"
    })
}}


WITH journal_entries AS (
    SELECT *
    FROM {{ref('netsuite_stitch_journal_entries')}}
),

non_journal_entries AS (
    SELECT *
    FROM {{ref('netsuite_stitch_non_journal_entries')}}
),

unioned as (

SELECT *
FROM journal_entries

UNION ALL

SELECT *
FROM non_journal_entries
),

grouped as (

SELECT
  account_name,
  ultimate_account_code,
  transaction_id,
  transaction_type,
  CASE
    WHEN transaction_type = 'JournalEntry'
      THEN ' '
    ELSE entity
  END AS entity_name,
  COALESCE(transaction_date) as transaction_date,
  COALESCE(period_date) as period_date,
  SUM(debit_ammount) as debit,
  SUM(credit_ammount) as credit
FROM
  unioned
GROUP BY
1,2,3,4,5)

SELECT

  account_name,
  ultimate_account_code,
  transaction_id,
  transaction_type,
  entity_name,
  transaction_date,
  period_date,
  CASE
    WHEN transaction_type = 'JournalEntry'
    IFF(debit - credit > 0, debit - credit, 0)
    ELSE debit
  END AS debit,
  CASE
    WHEN transaction_type = 'JournalEntry'
    IFF(debit - credit < 0, ABSOLUTE(debit - credit), 0)
    ELSE credit
  END AS credit,

FROM
   grouped



