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

subsidiaries AS (
     SELECT *
     FROM {{ref('netsuite_stitch_subsidiary')}}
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
          LEFT (tl.account_name,4)                  AS account_code,
          COALESCE(tl.entity_name, tl.memo)         AS entity,
          ap.accounting_period_id                   AS posting_period_id,
          d.department_name,
          d.parent_name                             AS parent_deparment_name,
          COALESCE(SUM(tl.debit), 0.00)      AS debit_amount,
          COALESCE(SUM(tl.credit), 0.00)     AS credit_amount
        FROM transactions t
          JOIN transaction_lines tl     ON t.transaction_id = tl.transaction_id
          JOIN accounting_periods ap    ON ap.accounting_period_id = t.posting_period_id
          JOIN subsidiaries s           ON s.subsidiary_id = t.subsidiary_id
          LEFT JOIN departments d       ON d.department_id = tl.department_id
        WHERE
              (LEFT (tl.account_name,4) BETWEEN '5000' AND '6999' AND LEFT (tl.account_name,4) != '5079')
        GROUP BY 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14
        )

SELECT
    e.transaction_id,
    e.transaction_type,
    e.transaction_date,
    e.period_date,
    e.subsidiary_id,
    e.subsidiary_name,
    e.transaction_currency_name,
    e.exchange_rate,
    e.account_name,
    e.account_code,
    e.entity,
    e.posting_period_id,
    e.department_name,
    e.parent_deparment_name,
    CASE
     WHEN e.subsidiary_name = 'GitLab Inc' OR e.transaction_currency_name = 'US Dollar'
      THEN 1
     ELSE r.current_rate END AS consolidated_exchange,
    IFF(e.transaction_currency_name = 'US Dollar', 1, e.exchange_rate) as exchange_factor,
    consolidated_exchange * e.debit_amount * exchange_factor AS debit_amount,
    consolidated_exchange * e.credit_amount * exchange_factor AS credit_amount
   FROM journal_entries e
     LEFT JOIN consolidated_exchange_rates r
       ON CAST(r.postingperiod AS INTEGER) = e.posting_period_id
              AND CAST(r.from_subsidiary AS INTEGER) = e.subsidiary_id