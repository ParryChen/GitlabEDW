{% docs gitlab_dotcom_user_activation_events_monthly%}

This model provides a summary of several event tables unioned together at the granularity of one row per user per month per type of events.

At the moment the following events are part of this table:

* `project_created`
* `issue_created`
* `merge_request_opened`

In months where a user does not record for a specific event for, a row will still be created with a count of zero.


This model provides `user_created_at_month` and `months_since_join_date` columns to allow for easy cohort and retention analysis. One difference between this model and the `gitlab_dotcom_retention_cohorts` model is that this model knows about activity for every single month, whereas the latter only uses the `created_at` and `last_activity_on` user timestamps and is forced to fill in the gaps for the months in the middle.

{% enddocs %}

{% docs gitlab_dotcom_user_issue_created_events_monthly%}

This model provides a summary of the  `gitlab_dotcom_issues` table at the granularity of one row per user per month.

In months where a user does not record for a specific event for, a row will still be created with a count of zero.

This model provides `user_created_at_month` and `months_since_join_date` columns to allow for easy cohort and retention analysis. One difference between this model and the `gitlab_dotcom_retention_cohorts` model is that this model knows about activity for every single month, whereas the latter only uses the `created_at` and `last_activity_on` user timestamps and is forced to fill in the gaps for the months in the middle.

This model is used to be the `gitlab_dotcom_user_activation_events_monthly` model that will be used as the foundational model of cohort analysis for Activation team

{% enddocs %}

{% docs gitlab_dotcom_user_merge_request_opened_events_monthly%}

This model provides a summary of the  `gitlab_dotcom_merge_requests` table at the granularity of one row per user per month.

In months where a user does not record for a specific event for, a row will still be created with a count of zero.

This model provides `user_created_at_month` and `months_since_join_date` columns to allow for easy cohort and retention analysis. One difference between this model and the `gitlab_dotcom_retention_cohorts` model is that this model knows about activity for every single month, whereas the latter only uses the `created_at` and `last_activity_on` user timestamps and is forced to fill in the gaps for the months in the middle.

This model is used to be the `gitlab_dotcom_user_activation_events_monthly` model that will be used as the foundational model of cohort analysis for Activation team

{% enddocs %}

{% docs gitlab_dotcom_user_projects_created_events_monthly%}

This model provides a summary of the  `gitlab_dotcom_projects` table at the granularity of one row per user per month.

In months where a user does not record for a specific event for, a row will still be created with a count of zero.

This model provides `user_created_at_month` and `months_since_join_date` columns to allow for easy cohort and retention analysis. One difference between this model and the `gitlab_dotcom_retention_cohorts` model is that this model knows about activity for every single month, whereas the latter only uses the `created_at` and `last_activity_on` user timestamps and is forced to fill in the gaps for the months in the middle.

This model is used to be the `gitlab_dotcom_user_activation_events_monthly` model that will be used as the foundational model of cohort analysis for Activation team

{% enddocs %}
