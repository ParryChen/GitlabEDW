# So a test has failed!

This document exists to capture common fixes for problems that may be surfaced by our dbt test suite. 

You will find the below document organized by test name, containing all documented errors for that test. 

NOTE: Most tests are meant to capture data quality concerns, so it's more important to investigate the cause of the failure than it is to remove the failure.

## General Checklist:
1. Make sure you are running the code behind the test against `analytics` instead of your scratch. 
2. Verify that the error is valid by reviewing the data that is surfacing the error
3. Go to the front-end of the data source and validate that it is not a data pipeline error
4. Create an issue in the data-analytics project, if the issue needs to contain Customer Names or other private information ensure the issue is confidential
5. Create a Merge Request from the issue for any required code changes. 


## Common Problems and their Solutions

###Test: zuora_renewal_subscription_date_range

-----------
Error Example:
```
Failure in test zuora_renewal_subscription_date_range (tests/data_test/zuora_renewal_subscription_date_range.sql)
  Got 1 results, expected 0.

  compiled SQL at target/compiled/gitlab_snowflake/data_test/zuora_renewal_subscription_date_range.sq
```

Steps to Resolve:

* Step 1: Follow the general checklist
* Step 2: Create an issue in finance asking the account be updated (in this case it's a reversed linkage). Cross link this to the analytics issue.
* Step 3: Filter out the zuora account in the base `zuora_account` model and submit your MR for review.
* Step 4: Create an issue to remove the filter and assign it to the next milestone, cross-link it to the original issue.
* Step 5: Once finance has confirmed that the account has been updated, create a MR to remove the filter. 
-----------

###Test: zuora_account_has_crm_id

Error Example:
```
Failure in test zuora_account_has_crm_id (tests/data_test/zuora_account_has_crm_id.sql)
  Got 1 results, expected 0.

  compiled SQL at target/compiled/gitlab_snowflake/data_test/zuora_account_has_crm_id.sql

```

Steps to Resolve:

* Step 1: Follow the general checklist
* Step 2: Create an issue in finance asking the account get updated with a salesforce_id. Cross link this to the analytics issue.
* Step 3: Filter out the zuora account in the base `zuora_account` model and submit your MR for review.
* Step 4: Create an issue to remove the filter and assign it to the next milestone, cross-link it to the original issue.
* Step 5: Once finance has confirmed that the account has been updated, create a MR to remove the filter. 

###Test: relationships_snowplow_web_events_*

Error Example:

```
Failure in test relationships_snowplow_web_events_scroll_depth_page_view_id__page_view_id__ref_snowplow_web_page_context_ (models/page_views/schema.yml)
  Got 15154 results, expected 0.
```

Steps to Resolve:

* Step 1: Most snowplow errors can be resolved by triggering a full dbt refresh as the models are incremental, request a full refresh to @tmurphy in the #analytics-pipelines Slack channel.
