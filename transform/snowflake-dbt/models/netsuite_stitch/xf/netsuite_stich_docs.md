{% docs netsuie_stitch_exchange_rates %}

In netsuite there are three currency rates to be mindful of:
- The currency rate of the transaction
- The base currency for the subsidiary where the transaction happened
- The base currency for the consolidated reporting (USD)

the exchange rate in the transaction goes from the transaction to be base currency.
`consolidated_exchange_rate` is the weighted average of conversion rates between the base currencies of subsidiaries. 

In example:

```
* Subsidiary B has a base currency of EURO
* Subsidiary A has a base currency of USD
* Transaction in A is done in Croatian Kuna
* Subsidiary B consolidates its revenue into parent-subsidiary A
```

The transaction will have an exchange rate of Kuna to EURO because that is the base of the subsidiary, so you have to do `transaction_amount`*`exchange_rate` to normalize to the subsidiary base currency

But if you want to consolidate to the parent-subsidiary you need normalized transaction * consolidated exchange rate.

{% enddocs %}

{% docs netsuie_stitch_journal_entries %}
This model aggregates the journal entries from Netsuite.

This model will consolidate individual line items that match accounts and code into a single transaction. 

We filter to the relevant set of accounting codes. 5xxx are COGS (Cost of Good Sold) accounts and 6xxx are expense accounts. 5079 is intercompany transfers and should not be counted.
{% enddocs %}


{% docs netsuie_stitch_non_journal_entries %}
This model aggregates the non journal entries from Netsuite. 

This model will consolidate individual line items that match accounts and code into a single transaction. 

We filter to the relevant set of accounting codes. 5xxx are COGS (Cost of Good Sold) accounts and 6xxx are expense accounts. 5079 is intercompany transfers and should not be counted.
{% enddocs %}

{% docs netsuie_stitch_all_entries %}
This model unions the journal and non journal entries together into a single, explorable table. 
{% enddocs %}

{% docs netsuie_stitch_general_ledger %}

The General Ledger report (matching the one in the Netsuite UI) provides credits and debits for each account for a given period.

In the Netsuite UI General Ledger report all transactions pertaining to a journal entry are tallied up and allocated to debit/credit depending on the outcome, example:

```
Transaction ID: 123
  - Credit 100 to R&D for entity "Alex"
  - Debit 200 to Cost of Sales for entity "Taylor"
```

Will be represented in the Netsuite General Ledger as:

```
 Journal Entry:
  - Entity Name: Blank
  - 200 Debit
```

This model matches the Netsuite reporting, and will aggregate Journal entries dismissing department/entities in order to achieve this.

If reporting on individual line items for journal entires is required, please use the `all_entries` model.

{% enddocs %}


{% docs netsuie_stitch_entries_col_transaction_date %}
The date of the transaction truncated to the day. 
{% enddocs %}


{% docs netsuie_stitch_entries_col_period_date %}
This represents the month the transaction occurred.
{% enddocs %}


{% docs netsuie_stitch_entries_col_subsidiary_id %}
Netsuite internal id for subsidiary.
{% enddocs %}


{% docs netsuie_stitch_entries_col_subsidiary_name %}
The subsidiary the transaction is tied to. Current options are: GitLab BV, GitLab GmbH, GitLab LTD, GitLab PTY LTD, Elimination Subsidiary.
GitLab Inc
{% enddocs %}


{% docs netsuie_stitch_entries_col_account_name %}
This is contains both the general ledger code and the name of what it represents. `6120 Marketing Programs : Demand Advertising` for example. 
{% enddocs %}


{% docs netsuie_stitch_entries_col_account_code %}
This is the 4 digit general code such as 6120 or 6031.
{% enddocs %}


{% docs netsuie_stitch_entries_col_entity %}
This contains information about the who and what of the transaction. In the case of contractors, this data has been masked.
{% enddocs %}


{% docs netsuie_stitch_entries_col_currency_name %}
The currency the original transaction occurred. 
{% enddocs %}


{% docs netsuie_stitch_entries_col_posting_period_id %}
Netsuite internal id for joining to Accounting Periods.
{% enddocs %}


{% docs netsuie_stitch_entries_col_department_name %}
High level department name such as G&A or Marketing.
{% enddocs %}


{% docs netsuie_stitch_entries_col_parent_deparment_name %}
The parent of the general department name if it has one.
{% enddocs %}


{% docs netsuie_stitch_entries_col_debit_amount %}
The amount debit for the transaction.
{% enddocs %}


{% docs netsuie_stitch_entries_col_credit_amount %}
The amount credited for the transaction.
{% enddocs %}


{% docs netsuie_stitch_entries_col_consolidated_exchange %}
The consolidated exchange rate which is used to match what we see in the Netsuite UI.
{% enddocs %}

