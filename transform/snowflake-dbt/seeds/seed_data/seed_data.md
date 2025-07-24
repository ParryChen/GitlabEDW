{% docs internal_gitlab_namespaces %}

A manual list of top level namespace paths and ids that should be considered internal to GitLab.  There is, at this time, no system of record for this information.

{% enddocs %}

{% docs internal_gitlab_installations %}

A manual list of installations that should be considered internal to GitLab.  There is, at this time, no system of record for this information.

{% enddocs %}

{% docs snowplow_gitlab_context_field_exclusions %}

Seed file containing fields to be excluded from Snowplow context flattening process.
This table defines which context fields should not be included in the automated 
flattening of Snowplow contexts, helping to control data processing scope and 
maintain performance by excluding unnecessary or problematic fields.

{% enddocs %}
