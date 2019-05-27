with source AS (
    SELECT *
    FROM {{ source('netsuite_fivetran', 'accounting_periods') }}

), renamed AS (

    SELECT accounting_period_id,
           name                     AS account_period_name,
           full_name                AS accounting_period_full_name,
          --keys
          fiscal_calendar_id,
          parent_id,
          year_id,

          -- dates
          closed_on::date           AS accounting_period_close_date,
          ending::date              AS accounting_period_end_date,
          starting::date            AS accounting_period_starting_date,
          -- info
          locked_accounts_payable   AS is_accounts_payable_locked,
          locked_accounts_receivable AS is_accounts_receivables_locked,
          locked_all                 AS is_all_locked,
          locked_payroll             AS is_payroll_locked,

          closed                    AS is_accouting_period_closed,
          closed_accounts_payable   AS is_accounts_payable_closed,
          closed_accounts_receivable AS is_accounts_receivables_closed,
          closed_all                AS is_all_closed,
          closed_payroll            AS is_payroll_closed,

          isinactive                AS is_accounting_period_inactive,
          is_adjustment             AS is_accounting_period_adjustment,

          quarter                   AS is_quarter,
          year_0                    AS is_year

          --meta
          date_last_modified::date   AS date_last_modified
    FROM source

)

SELECT *
FROM renamed
