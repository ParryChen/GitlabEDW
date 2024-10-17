# Internal Only Filtering Request

## Request Details

**Reason for the request and business impact:**
[Please provide a detailed explanation of why this data is needed and the expected business impact of this filtering]

## Tables to Backfill Checklist

Please check the tables that need to be backfilled:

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

## Data Engineer Tasks

- [ ] Review the request and assess the impact
- [ ] Rename the table
   - ALTER TABLE <TABLE_NAME>_INTERNAL_ONLY RENAME TO <TABLE_NAME>_INTERNAL_ONLY_TEMP;
- [ ] Clear the corresponding Airflow task
- [ ] Revert the table name to its original
- [ ] Verify data integrity and consistency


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


/label ~"internal_only"
