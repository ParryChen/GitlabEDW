# Internal Only Filtering Request

## Request Details

**Reason for the request and business impact:**
[Please provide a detailed explanation of why this data is needed and the expected business impact of this filtering]

## Requestor Checklist

Please ensure you have completed the following:

- [ ] I have read and understood the [Internal Only Filtering handbook page](https://internal.gitlab.com/handbook/enterprise-data/platform/pipelines/#internal-only-filtering).
- [ ] I have started a Merge Request to include the project or namespace in the appropriate CSV file:
  - [ ] For projects: [internal_gitlab_projects.csv](https://gitlab.com/gitlab-data/analytics/-/blob/master/transform/snowflake-dbt/data/internal_gitlab_projects.csv)
  - [ ] For namespaces: [internal_gitlab_namespaces.csv](https://gitlab.com/gitlab-data/analytics/-/blob/master/transform/snowflake-dbt/data/internal_gitlab_namespaces.csv)
- [ ] Link to the Merge Request: [Insert MR link]

## Tables to Backfill Checklist

Please review the tables that require backfilling. If you're uncertain about any, leave them unchecked and share the Snowflake query you're using, along with details on where the data is missing, in a comment:

- [ ] ci_builds
- [ ] ci_pipelines
- [ ] epics
- [ ] issues
- [ ] labels
- [ ] merge_requests
- [ ] namespaces
- [ ] notes
- [ ] projects
- [ ] routes
- [ ] milestones

## Data team Tasks

- [ ] Review MR and run the `build_changes` job with the [appropriate settings](https://handbook.gitlab.com/handbook/enterprise-data/platform/ci-jobs/#build_changes) to refresh the seeds
- [ ] Assign to Maintainer for merging

## Data Engineer Tasks

1. [ ] Review the request and assess the impact
2. [ ] Rename the table
   - ALTER TABLE <TABLE_NAME>_INTERNAL_ONLY RENAME TO <TABLE_NAME>_INTERNAL_ONLY_TEMP;
3. [ ] Clear the corresponding Airflow task
4. [ ] Revert the table name to its original
5. [ ] Verify data integrity and consistency

## Analytics Engineer Tasks

1. Full refresh the relevant dedupe source tables:
   - [ ] gitlab_dotcom_ci_builds_internal_only_dedupe_source
   - [ ] gitlab_dotcom_ci_pipelines_internal_only_dedupe_source
   - [ ] gitlab_dotcom_epics_internal_only_dedupe_source
   - [ ] gitlab_dotcom_issues_internal_only_dedupe_source
   - [ ] gitlab_dotcom_labels_internal_only_dedupe_source
   - [ ] gitlab_dotcom_merge_requests_internal_only_dedupe_source
   - [ ] gitlab_dotcom_namespaces_internal_only_dedupe_source
   - [ ] gitlab_dotcom_notes_internal_only_dedupe_source
   - [ ] gitlab_dotcom_projects_internal_only_dedupe_source
   - [ ] gitlab_dotcom_milestones_internal_only_dedupe_source
   - [ ] gitlab_dotcom_routes_internal_only_dedupe_source
2. [ ] Ensure data is flowing correctly into the final source tables
3. [ ] Validate data consistency and integrity


/label ~"internal_only" ~Triage ~"workflow::1 - triage" ~"Triage::Analytics"


