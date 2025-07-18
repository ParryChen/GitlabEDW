## Requester Checklist

- [ ] **Update the seed file**: Add your installation to [internal_gitlab_installations.csv](https://gitlab.com/gitlab-data/analytics/-/blob/master/transform/snowflake-dbt/seeds/seed_data/internal_gitlab_installations.csv) in this MR
- [ ] **Assign to Data Engineering triage**:
    - Find the current DE on triage using the [Data Team triage calendar](link) or tag `@dataplatformtriage` in Slack
    - Leave this comment for the DE:
        ```
        @<DE_username>, as the DE on triage, can you please help complete this MR by following the 'Reviewer Checklist' below?
        ```

## Reviewer Checklist

- [ ] **Review and merge**: Approve and merge the seed file changes
- [ ] **Run the refresh**: Follow the [internal_installations.md runbook](https://gitlab.com/gitlab-data/runbooks/-/blob/main/Gitlab_dotcom/internal_table_refresh/internal_installations.md) to refresh the table
    - ⏱️ **Time estimate**: ~3 minutes
