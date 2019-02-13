{% docs zuora_subscription %}

This table is the base table for Zuora subscriptions.

The first step in preparing this base table is flattening the data in it. When a subscription has two renewal subscriptions, they are stored with `||` separators. This transformation is appropraite for a base model, as it is about making the data usable instead of transforming it in a fundamental way.

This model also removes all subscriptions that are marked as "Exclude from Analysis". It also creates a slug of the subscription name and the renewal subscription name (if it exists) using the user-defined function (UDF) "zuora_slugify".

There is a test specifically to validate this.

#### Zuora Slugify UDF
This function is used to simplify Zuora subscriptions names. Subscription names, by default, are unique. However, they can have basically any character they want in them, including arbitrary amounts of whitespace. The original idea was to truly slugify the name but that wasn't unique enough across subscriptions. We did have an issue where links to renewal subscriptions were not being copied correctly. Creating a slug that simply replaces most characters with hyphens maintained uniqueness but made it easier to reason about how the data was incorrectly formatted. It in the end it may not be wholly necessary, but from a programming perspective it is a bit easier to reason about.

{% enddocs %}