SELECT transaction_id,
        transaction_type,
        --external_transaction_id,
        --transaction_date,
        --transaction_number,
        --entity_id,
        --entity_name,
        posting_period_id,
        post_period_name,
        to_date(posting_period_name, 'Mon YYYY') 	AS period_date,
        department_id,
        department_name,
        subsidiary_id,
        subsidiary_name,
        currency_id (currency_ref_id)
        currency_name
        duedate
        memo
        sales effective date
        balance
        account id
        account name,
        exchange rate,
        total,
        status,
        unapplied,
        ar_acct_id,
        ar_acct_name,
        customer_id,
        customer_name,
        payment,
        payment_method_id,
        payment_method_name,
        to_ach,
        apply_list,
        line_list,
        item_list,
FROM raw.netsuite_fivetran.transactions
