WITH transactions AS (
     SELECT *
     FROM {{ref('netsuite_fivetran_transactions')}}
),

transaction_lines AS (
     SELECT *
     FROM {{ref('netsuite_fivetran_transaction_lines_xf')}}
),

accounting_periods AS (
     SELECT *, ROW_NUMBER() OVER (PARTITION BY accounting_period_id ORDER BY accounting_period_starting_date DESC) as rank_in_key
     FROM {{ref('netsuite_fivetran_accounting_periods')}}
),

accounts AS (
     SELECT *
     FROM {{ref('netsuite_fivetran_account_xf')}}
),

currencies AS (
     SELECT *
     FROM {{ref('netsuite_fivetran_currencies')}}
),

subsidiaries AS (
     SELECT *
     FROM {{ref('netsuite_fivetran_subsidiaries')}}
),

departments AS (
     SELECT *
     FROM {{ref('netsuite_fivetran_departments')}}
),

parent_departments AS (
     SELECT *
     FROM {{ref('netsuite_fivetran_departments')}}
     WHERE parent_department_id IS NULL
),


entities AS (
     SELECT *
     FROM {{ref('netsuite_fivetran_entities')}}
),

consolidated_exchange_rates AS (
     SELECT *
     FROM {{ref('netsuite_fivetran_consolidated_exchange_rates')}}
), entries AS (

    SELECT
          t.transaction_id,
          t.transaction_type,
          t.transaction_date,
          ap.accounting_period_starting_date as period_date,
          tl.subsidiary_id,
          s.subsidiary_name,
          c.currency_name                           AS transaction_currency_name,
          t.exchange_rate                           AS exchange_rate,
          tl.account_name,
          a.unique_account_number                     AS unique_account_number,
          a.account_number                            AS account_number,
          a.ultimate_account_number                   AS ultimate_account_number,
          COALESCE(e.entity_name, tl.memo)         AS entity,
          ap.accounting_period_id                   AS posting_period_id,
          d.department_name,
          COALESCE(pd.department_name, 'zNeed Accounting Reclass') AS parent_department_name,
          IFF(SUM(tl.amount) >= 0, COALESCE(SUM(tl.amount), 0.00), 0.00)             AS debit_amount,
          IFF(SUM(tl.amount) < 0, COALESCE(SUM(tl.amount), 0.00), 0.00)             AS credit_amount
        FROM transactions t
        JOIN transaction_lines tl     ON t.transaction_id = tl.transaction_id
        JOIN accounting_periods ap    ON ap.accounting_period_id = t.accounting_period_id and rank_in_key = 1
        JOIN accounts a               ON tl.account_id = a.account_id
        JOIN subsidiaries s           ON tl.subsidiary_id = s.subsidiary_id
        JOIN departments d       ON d.department_id = tl.department_id
        JOIN currencies c     ON t.currency_id = c.currency_id
        JOIN entities e       ON t.entity_id =  e.entity_id
        LEFT JOIN parent_departments pd  ON d.parent_department_id = pd.department_id
        WHERE (ultimate_account_number BETWEEN '5000' AND '6999' AND ultimate_account_number != '5079')
        AND a.account_name NOT IN ('5079 - Intercompany COGS','6079 - Intercompany')
        GROUP BY 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16

), final as (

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
            e.account_number,
            e.unique_account_number,
            e.ultimate_account_number,
            e.entity,
            e.posting_period_id,
            e.department_name,
            e.parent_department_name,
            CASE WHEN e.subsidiary_name = 'GitLab Inc'
              THEN 1
             ELSE r.average_rate
            END AS consolidated_exchange,
            IFF(e.exchange_rate IS NULL, 1, e.exchange_rate) AS exchange_factor,
            IFF(e.transaction_type != 'VendorCredit' AND e.amount >= 0, consolidated_exchange * e.amount * exchange_factor, 0) AS debit_amount,
            IFF(e.transaction_type = 'VendorCredit' OR e.amount < 0, ABS(consolidated_exchange * e.amount * exchange_factor), 0) AS credit_amount
        FROM entries e
        LEFT JOIN consolidated_exchange_rates r
         ON CAST(r.accounting_period_id AS INTEGER) = e.posting_period_id
         AND CAST(r.from_subsidiary_id AS INTEGER) = e.subsidiary_id

)

SELECT *
FROM final