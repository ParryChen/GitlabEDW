{% docs zuora_subscription %}

This table is the base table for Zuora subscriptions.

It removes all subscriptions that are marked as "Exclude from Analysis". It also creates a slug of the subscription name and the renewal subscriptiion name (if it exists) using the user-defined function (UDF) "zuora_slugify".

There is a test specifically to validate this.

{% enddocs %}


{% docs zuora_subscription_xf %}

This table is the transformed table for Zuora subscriptions.

The `zuora_subs` CTE deduplicates Zuora subscriptions. Zuora keeps track of different versions of a subscription via the field "version". However, it's possible for there to be multiple version of a single Zuora version. The data with account_id = '2c92a0fc55a0dc530155c01a026806bd' in the base zuora_subscription table exemplifies this. There are multiple rows with a version of 4. The CTE adds a row number based on the updated_date where a value of 1 means it's the newest version of that version.

The `renewal_subs` CTE creates a lookup table for renewal subscriptions, their parent, and the earliest contract start date. The `contract_effective_date` field was found to be the best identifier for a subscriptions cohort, hence why we're finding the earliest relevant one here.

The final select statement creates a new field specifically for counting subscriptions and generates appropriate cohort dates. It also filters subscriptions down to those that have either "Active" or "Cancelled" statuses since those are the only ones that we care about. It also pickes the most recent version of a subscription.

{% enddocs %}