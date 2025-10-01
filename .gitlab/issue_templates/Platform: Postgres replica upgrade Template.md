# PostgreSQL Upgrade for {DATABASE_TYPE} Database

**Database Type:** {CI/MAIN/SEC}  
**Upgrade Date Range:** {START_DATE} to {END_DATE}  
**Reference Issue:** {LINK_TO_PREP_ISSUE}



## Pre-Upgrade Preparation

| Status | Date Time | DRI | Task |
|--------|-----------|-----|------|
| | {DATE} {TIME} UTC | @{OWNER} | Send notification to Monte Carlo to stop monitoring `RAW.TAP_POSTGRES` for {DATABASE_TYPE} database between {START_DATE} {TIME} UTC to {END_DATE} {TIME} UTC |
| | {DATE} | @{OWNER} | Send outage notification in the data channel for data staleness:<br>Hi All, :fyi:<br>The SAAS gitlab.com Postgres upgrade for our **{DATABASE_TYPE}** database clusters is scheduled for {START_DATE} to {END_DATE}. Due to this, the gitlab.com {DATABASE_TYPE} related data will not be refreshed between {START_DATE} to {END_DATE_PLUS_1}. DRI for the Refresh: `@{OWNER}` The link to the data team issue with step-by-step progress: {ISSUE_LINK} `cc @datateam @product-analysts` |

---

## During Upgrade - Pause Operations

| Status | Date Time | DRI | Task |
|--------|-----------|-----|------|
| | {DATE} {TIME} UTC | @{OWNER} | Pause the **{DATABASE_TYPE} Database pipeline** in the [project](https://gitlab.com/gitlab-com/gl-infra/data-server-rebuild-ansible/-/pipeline_schedules):<br>- `Daily Data Team {DATABASE_TYPE} Replica Rebuild at 01:10 UTC`<br>- `Daily Data Team {DATABASE_TYPE} Replica Rebuild at 13:10 UTC` |
| | {DATE} {TIME} UTC | @{OWNER} | Pause the Airflow DAGs for {DATABASE_TYPE} database:<br>- `el_gitlab_com_{database_type}_db_extract`<br>- `el_gitlab_com_{database_type}_db_incremental_backfill`<br>- `el_gitlab_com_{database_type}_scd_db_sync` |
| | {DATE} | @{OWNER} | Collaborate with SREs to merge changes in ansible rebuild replica project post approval |

---

## Post-Upgrade - Connectivity Verification (If Needed)

| Status | Date Time | DRI | Task |
|--------|-----------|-----|------|
| | {DATE} (If needed) | @{OWNER} | Check connectivity to the new IP address of the replica DB by changing IP host secret `GITLAB_COM_{DATABASE_TYPE}_DB_HOST` in testing namespace and run the {DATABASE_TYPE} pipeline DAG from local |
| | {DATE} (If needed) | @{OWNER} | Update the IP address in HashiCorp Vault/Kube secrets (both airflow and testing namespace) and GitLab CI variables of the data team analytics repo. Annotate them so that the changes reflect immediately |

---

## Post-Upgrade - Resume Operations

| Status | Date Time | DRI | Task |
|--------|-----------|-----|------|
| | {DATE} | @{OWNER} | Resume **{DATABASE_TYPE} Database pipeline** in [project](https://gitlab.com/gitlab-com/gl-infra/data-server-rebuild-ansible/-/pipeline_schedules):<br>- `Daily Data Team {DATABASE_TYPE} Replica Rebuild at 01:00 UTC`<br>- `Daily Data Team {DATABASE_TYPE} Replica Rebuild at 13:00 UTC`<br>Manually trigger the 01:10 AM UTC schedule to kick off database refresh |
| | {DATE} {TIME} UTC | @{OWNER} | Pause DBT DAG for gitlab-com `t_gitlab_com_db_dbt` so we can run this after the database data catch-up is complete |
| | {DATE} {TIME} UTC | @{OWNER} | Resume Airflow DAGs for {DATABASE_TYPE} database:<br>- `el_gitlab_com_{database_type}_db_extract`<br>- `el_gitlab_com_{database_type}_db_incremental_backfill`<br>- `el_gitlab_com_{database_type}_scd_db_sync`<br>This can be done as soon as {DATABASE_TYPE} database is refreshed |
| | {DATE} {TIME} UTC | @{OWNER} | Resume DBT DAG for gitlab-com `t_gitlab_com_db_dbt`. This can be released as soon as we get the upstream DAG completion |
| | {DATE} {TIME} UTC | @{OWNER} | Send outage completion notification once the pipeline has completed its run successfully |

---

## Variables Reference

When creating a new issue from this template, replace the following placeholders:

- `{DATABASE_TYPE}`: CI, MAIN, or SEC
- `{database_type}`: ci, main, or sec (lowercase for DAG names)
- `{START_DATE}`: Upgrade start date (YYYY-MM-DD)
- `{END_DATE}`: Upgrade end date (YYYY-MM-DD)
- `{END_DATE_PLUS_1}`: Day after upgrade end date
- `{DATE}`: Specific task date
- `{TIME}`: Specific task time
- `{OWNER}`: Task owner GitLab handle
- `{LINK_TO_PREP_ISSUE}`: Link to preparation issue
- `{ISSUE_LINK}`: Link to this tracking issue