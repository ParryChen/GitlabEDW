WITH transactions AS (

     SELECT *
     FROM {{ref('netsuite_stitch_transactions_xf')}}

),

transaction_lines AS (
     SELECT *
     FROM {{ref('netsuite_stitch_transaction_line_list')}}
        ),

accounting_periods AS (
     SELECT *
     FROM {{ref('netsuite_stitch_accounting_periods')}}
        ),

accounts AS (
     SELECT *
     FROM {{ref('netsuite_stitch_account_xf')}}

),

departments AS (
     SELECT *
     FROM {{ref('netsuite_stitch_department')}}
        ),

consolidated_exchange_rates AS (
     SELECT *
     FROM {{ref('netsuite_stitch_consolidated_exchange_rates')}}
        ),

journal_entries AS (
    SELECT
          t.transaction_id,
          t.transaction_type,
          t.transaction_date,
          t.period_date,
          t.subsidiary_id,
          t.subsidiary_name,
          t.currency_name                           AS transaction_currency_name,
          t.exchange_rate,
          tl.account_name,
          a.unique_account_code                     AS unique_account_code,
          a.account_code                            AS account_code,
          a.ultimate_account_code                   AS ultimate_account_code,
          COALESCE(tl.entity_name, tl.memo)         AS entity,
          ap.accounting_period_id                   AS posting_period_id,
          d.department_name,
          d.parent_name                             AS parent_deparment_name,
          COALESCE(SUM(tl.debit), 0.00)      AS debit_amount,
          COALESCE(SUM(tl.credit), 0.00)     AS credit_amount
        FROM transactions t
          JOIN transaction_lines tl     ON t.transaction_id = tl.transaction_id
          JOIN accounting_periods ap    ON ap.accounting_period_id = t.posting_period_id
          JOIN accounts a               ON tl.account_id = a.account_id
          LEFT JOIN departments d       ON d.department_id = tl.department_id
        WHERE
              (ultimate_account_code BETWEEN '5000' AND '6999' AND ultimate_account_code != '5079')
        GROUP BY 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16
        )

SELECT
    e.transaction_id,
    CASE
      WHEN e.transaction_type IS NULL
       THEN 'JournalEntry'
      ELSE e.transaction_type
    END AS transaction_type,
    e.transaction_date,
    e.period_date,
    e.subsidiary_id,
    e.subsidiary_name,
    e.transaction_currency_name,
    e.exchange_rate,
    e.account_name,
    e.account_code,
    e.unique_account_code,
    e.ultimate_account_code,
    e.entity,
    e.posting_period_id,
    e.department_name,
    e.parent_deparment_name,
    CASE
     WHEN e.subsidiary_name = 'GitLab Inc' OR e.transaction_currency_name = 'US Dollar'
      THEN 1
     ELSE r.current_rate
    END AS consolidated_exchange,
    IFF(e.transaction_currency_name = 'US Dollar', 1, e.exchange_rate) as exchange_factor,
    consolidated_exchange * e.debit_amount * exchange_factor AS debit_amount,
    consolidated_exchange * e.credit_amount * exchange_factor AS credit_amount
   FROM journal_entries e
     LEFT JOIN consolidated_exchange_rates r
       ON CAST(r.postingperiod AS INTEGER) = e.posting_period_id
              AND CAST(r.from_subsidiary AS INTEGER) = e.subsidiary_id