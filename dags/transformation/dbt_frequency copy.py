"""Gitlab COM DBT DAG """

import os
from datetime import datetime
from croniter import croniter

from airflow import DAG
from airflow.contrib.operators.kubernetes_pod_operator import KubernetesPodOperator


from airflow_utils import (
    gitlab_defaults,
    slack_failed_task,
    DBT_IMAGE,
    dbt_install_deps_nosha_cmd,
    gitlab_pod_env_vars,
    run_command_test_exclude,
)

from kube_secrets import (
    GIT_DATA_TESTS_CONFIG,
    GIT_DATA_TESTS_PRIVATE_KEY,
    SALT,
    SALT_EMAIL,
    SALT_IP,
    SALT_NAME,
    SALT_PASSWORD,
    SNOWFLAKE_ACCOUNT,
    SNOWFLAKE_LOAD_USER,
    SNOWFLAKE_LOAD_PASSWORD,
    SNOWFLAKE_LOAD_ROLE,
    SNOWFLAKE_LOAD_WAREHOUSE,
    SNOWFLAKE_PASSWORD,
    SNOWFLAKE_TRANSFORM_ROLE,
    SNOWFLAKE_TRANSFORM_SCHEMA,
    SNOWFLAKE_TRANSFORM_WAREHOUSE,
    SNOWFLAKE_USER,
    MCD_DEFAULT_API_ID,
    MCD_DEFAULT_API_TOKEN,
    SNOWFLAKE_STATIC_DATABASE,
)

from kubernetes_helpers import get_affinity, get_toleration

# Load the env vars into a dict and set env vars
env = os.environ.copy()
GIT_BRANCH = env["GIT_BRANCH"]

dbt_secrets = [
    GIT_DATA_TESTS_CONFIG,
    GIT_DATA_TESTS_PRIVATE_KEY,
    SALT,
    SALT_EMAIL,
    SALT_IP,
    SALT_NAME,
    SALT_PASSWORD,
    SNOWFLAKE_ACCOUNT,
    SNOWFLAKE_LOAD_USER,
    SNOWFLAKE_LOAD_PASSWORD,
    SNOWFLAKE_LOAD_ROLE,
    SNOWFLAKE_LOAD_WAREHOUSE,
    SNOWFLAKE_PASSWORD,
    SNOWFLAKE_TRANSFORM_ROLE,
    SNOWFLAKE_TRANSFORM_SCHEMA,
    SNOWFLAKE_TRANSFORM_WAREHOUSE,
    SNOWFLAKE_USER,
    MCD_DEFAULT_API_ID,
    MCD_DEFAULT_API_TOKEN,
    SNOWFLAKE_STATIC_DATABASE,
]


# Dictionary containing the configuration values for the various Postgres
# DBs for which we need to run DBT snapshots,
# De dupe model and DBT test on source and model.
config_dict = {
    "dbt_24_hour": {
        "dag_name": "dbt_24_hour",
        "dbt_selector": "24_hour",
        "start_date": datetime(2022, 9, 12),
        "dbt_schedule_interval": "30 6 * * *",
        "task_name": "dbt_24_hour",
        "description": "This DAG does incremental refresh of the gitlab customer database,run snapshot on source table and DBT test",
    },
    "dbt_12_hour": {
        "dag_name": "dbt_12_hour",
        "dbt_selector": "12_hour",
        "start_date": datetime(2022, 9, 12),
        "dbt_schedule_interval": "30 6,18 * * *",
        "task_name": "dbt_12_hour",
        "description": "This DAG does incremental refresh of the gitlab customer database,run snapshot on source table and DBT test",
    },
    "dbt_6_hour": {
        "dag_name": "dbt_6_hour",
        "dbt_selector": "6_hour",
        "start_date": datetime(2022, 9, 12),
        "dbt_schedule_interval": "30 0,6,12,18 * * *",
        "task_name": "dbt_6_hour",
        "description": "This DAG does incremental refresh of the gitlab customer database,run snapshot on source table and DBT test",
    },
    "dbt_15_min": {
        "dag_name": "dbt_15_min",
        "dbt_selector": "15_min",
        "start_date": datetime(2022, 9, 12),
        "dbt_schedule_interval": "*/15 * * * *",
        "task_name": "dbt_15_min",
        "description": "This DAG does incremental refresh of the gitlab customer database,run snapshot on source table and DBT test",
    },
}

# DAG argument for scheduling the DAG
dbt_dag_args = {
    "depends_on_past": False,
    "on_failure_callback": slack_failed_task,
    "owner": "airflow",
    "retries": 0,
    "trigger_rule": "all_success",
}


def dbt_evaluate_run_date(timestamp: datetime, exclude_schedule: str) -> bool:
    """
    Simple function written to exclude a given schedule, currently only checking against dates.
    Designed to exclude the first Sundays of a given month from the schedule as this is the only date
    the full refresh now runs on.
    :param timestamp: Current run date
    :param exclude_schedule: Cron schedule to exclude
    :return: Bool, false if it is the first Sunday of the month.
    """
    next_run = croniter(exclude_schedule).get_next(datetime)
    # Excludes the first sunday of every month, this is captured by the regular full refresh.
    if next_run.date() == timestamp.date():
        return True

    return False


# NB - Only the date is needed from this schedule, this is configured to exclude the first Sunday of the month
exclusion_schedule = "* * * * SUN#1"


def dbt_tasks(dbt_selector, dbt_task_name, dbt_full_refresh):
    """Define all the DBT Task"""

    # Run de dupe / rename /scd model
    model_build_cmd = f"""
        {dbt_install_deps_nosha_cmd} &&
        export SNOWFLAKE_TRANSFORM_WAREHOUSE="TRANSFORMING_L" &&
        export DBT_EXCLUDE_RESOURCE_TYPES="test" &&
        export DBT_PROFILES_DIR="profile" &&
        export DBT_TARGET="prod" &&
        export DBT_FULL_REFRESH={dbt_full_refresh} &&
        dbt build --selector {dbt_selector} ; ret=$?;
        montecarlo import dbt-run --manifest target/manifest.json --run-results target/run_results.json --project-name gitlab-analysis; exit $ret
    """
    build_task = KubernetesPodOperator(
        **gitlab_defaults,
        image=DBT_IMAGE,
        task_id=f"{dbt_task_name}-build",
        trigger_rule="all_done",
        name=f"{dbt_task_name}-build",
        secrets=dbt_secrets,
        env_vars=gitlab_pod_env_vars,
        arguments=[model_build_cmd],
        affinity=get_affinity("dbt"),
        tolerations=get_toleration("dbt"),
    )

    # Test all source models
    model_test_cmd = f"""
        {dbt_install_deps_nosha_cmd} &&
        export DBT_PROFILES_DIR="profile" &&
        export DBT_TARGET="prod" &&
        dbt test --selector {dbt_selector} ; ret=$?;
        montecarlo import dbt-run --manifest target/manifest.json --run-results target/run_results.json --project-name gitlab-analysis; exit $ret
    """
    test_task = KubernetesPodOperator(
        **gitlab_defaults,
        image=DBT_IMAGE,
        task_id=f"{dbt_task_name}-model-test",
        trigger_rule="all_done",
        name=f"{dbt_task_name}-model-test",
        secrets=dbt_secrets,
        env_vars=gitlab_pod_env_vars,
        arguments=[model_test_cmd],
        affinity=get_affinity("dbt"),
        tolerations=get_toleration("dbt"),
    )

    return build_task, test_task


# Loop through each config_dict and generate a DAG
for source_name, config in config_dict.items():
    dbt_dag_args["start_date"] = config["start_date"]

    dbt_transform_dag = DAG(
        f"{config['dag_name']}",
        default_args=dbt_dag_args,
        schedule_interval=config["dbt_schedule_interval"],
        description=config["description"],
        catchup=False,
    )

    with dbt_transform_dag:
        dbt_selector = f"{config['dbt_selector']}"
        dbt_task_identifier = f"{config['task_name']}"
        dbt_full_refresh = dbt_evaluate_run_date(datetime.now(), exclusion_schedule)
        (
            dbt_build_task,
            dbt_test_task,
        ) = dbt_tasks(dbt_selector, dbt_task_identifier, dbt_full_refresh)

    # DAG flow using 3 DBT steps
    dbt_build_task >> dbt_test_task

    globals()[f"{config['dag_name']}"] = dbt_transform_dag
