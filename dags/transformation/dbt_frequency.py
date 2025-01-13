"""DBT DAG """

import os
from datetime import datetime, timedelta
from cronsim import CronSim
from typing import Dict, Tuple, List, Callable
from functools import partial
from dataclasses import dataclass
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


@dataclass(frozen=True)
class DbtConfig:
    dag_name: str
    dbt_selector: str
    start_date: datetime
    dbt_schedule_interval: str
    task_name: str
    description: str


def create_config_dict() -> Dict[str, DbtConfig]:
    """Create immutable configuration dictionary"""
    return {
        "dbt_twenty_four_hour": DbtConfig(
            dag_name="dbt_twenty_four_hour",
            dbt_selector="twenty_four_hour",
            start_date=datetime(2025, 1, 1),
            dbt_schedule_interval="30 1 * * *",
            task_name="dbt_twenty_four_hour",
            description="This DAG does incremental refresh of the gitlab customer database,run snapshot on source table and DBT test",
        ),
        "dbt_twelve_hour": DbtConfig(
            dag_name="dbt_twelve_hour",
            dbt_selector="twelve_hour",
            start_date=datetime(2025, 1, 1),
            dbt_schedule_interval="0 1,13 * * *",
            task_name="dbt_twelve_hour",
            description="This DAG does incremental refresh of the gitlab customer database,run snapshot on source table and DBT test",
        ),
        "dbt_six_hour": DbtConfig(
            dag_name="dbt_six_hour",
            dbt_selector="six_hour",
            start_date=datetime(2025, 1, 1),
            dbt_schedule_interval="30 0,6,12,18 * * *",
            task_name="dbt_six_hour",
            description="This DAG does incremental refresh of the gitlab customer database,run snapshot on source table and DBT test",
        ),
        "dbt_fifteen_minute": DbtConfig(
            dag_name="dbt_fifteen_minute",
            dbt_selector="fifteen_minute",
            start_date=datetime(2025, 1, 1),
            dbt_schedule_interval="*/15 * * * *",
            task_name="dbt_fifteen_minute",
            description="This DAG does incremental refresh of the gitlab customer database,run snapshot on source table and DBT test",
        ),
    }


def create_dbt_command(
    cmd_type: str, dbt_selector: str, dbt_full_refresh: bool = False
) -> str:
    """Pure function to generate DBT commands"""
    base_cmd = f"{dbt_install_deps_nosha_cmd} && export DBT_PROFILES_DIR='profile' && export DBT_TARGET='prod'"

    commands = {
        "build": f"""
            {base_cmd} &&
            export SNOWFLAKE_TRANSFORM_WAREHOUSE="TRANSFORMING_L" &&
            export DBT_EXCLUDE_RESOURCE_TYPES="test" &&
            export DBT_FULL_REFRESH={dbt_full_refresh} &&
            dbt build --selector {dbt_selector}
        """,
        "test": f"""
            {base_cmd} &&
            dbt test --selector {dbt_selector}
        """,
    }

    monte_carlo_cmd = "; ret=$?; montecarlo import dbt-run --manifest target/manifest.json --run-results target/run_results.json --project-name gitlab-analysis; exit $ret"
    return commands[cmd_type].strip() + monte_carlo_cmd


def create_kubernetes_operator(
    task_type: str, dbt_selector: str, task_name: str, dbt_full_refresh: bool
) -> KubernetesPodOperator:
    """Factory function for creating KubernetesPodOperator"""
    return KubernetesPodOperator(
        **gitlab_defaults,
        image=DBT_IMAGE,
        task_id=f"{task_name}-{task_type}",
        trigger_rule="all_done",
        name=f"{task_name}-{task_type}",
        secrets=dbt_secrets,
        env_vars=gitlab_pod_env_vars,
        arguments=[create_dbt_command(task_type, dbt_selector, dbt_full_refresh)],
        affinity=get_affinity("dbt"),
        tolerations=get_toleration("dbt"),
    )


def create_dbt_tasks(
    config: DbtConfig, should_refresh: bool
) -> Tuple[KubernetesPodOperator, KubernetesPodOperator]:
    """Pure function to create DBT tasks"""
    create_operator = partial(
        create_kubernetes_operator,
        dbt_selector=config.dbt_selector,
        task_name=config.task_name,
        dbt_full_refresh=should_refresh,
    )

    return (create_operator(task_type="build"), create_operator(task_type="test"))


def should_run_full_refresh(  # it may only be sudo code from Duo at the moment
    timestamp: datetime, refresh_schedule: str, dbt_schedule: str
) -> bool:
    """
    Determine if full refresh should run based on two conditions:
    1. Is it the first instance according to the DAG's schedule interval?
    2. Is it the first Sunday of the month?

    Args:
        timestamp: Current timestamp to check
        refresh_schedule: Cron expression for refresh schedule
        dbt_schedule: DAG's schedule interval in cron format

    Returns:
        bool: True if both conditions are met
    """
    # Check if it's the first Sunday of the month
    sunday_cron = CronSim(refresh_schedule)
    next_sunday = sunday_cron.next_date(timestamp)
    is_first_sunday = next_sunday.date() == timestamp.date()

    # Check if it's the first instance of the schedule interval
    schedule_cron = CronSim(dbt_schedule)
    previous_run = schedule_cron.prev_date(timestamp)
    next_run = schedule_cron.next_date(timestamp)

    # If this is the first instance in the schedule interval,
    # the previous run will be in a different interval than the next run
    is_first_instance = (
        previous_run.minute != next_run.minute
        or previous_run.hour != next_run.hour
        or previous_run.day != next_run.day
        or previous_run.month != next_run.month
    )

    return is_first_sunday and is_first_instance


def create_dag(config: DbtConfig, dag_args: Dict) -> DAG:
    """Factory function for creating DAG"""
    return DAG(
        config.dag_name,
        default_args=dag_args,
        schedule_interval=config.dbt_schedule_interval,
        description=config.description,
        catchup=False,
    )


def main():
    """Main function to orchestrate DAG creation"""
    configs = create_config_dict()
    dag_args = {
        "depends_on_past": False,
        "on_failure_callback": slack_failed_task,
        "owner": "airflow",
        "retries": 0,
        "trigger_rule": "all_success",
    }

    refresh_schedule = "0 0 * * SUN#1"  # First Sunday of every month at midnight
    current_time = datetime.now()

    for config in configs.values():
        dag_args["start_date"] = config.start_date
        should_refresh = should_run_full_refresh(
            current_time, refresh_schedule, config.dbt_schedule_interval
        )

        dag = create_dag(config, dag_args)

        with dag:
            build_task, test_task = create_dbt_tasks(config, should_refresh)
            build_task >> test_task

        globals()[config.dag_name] = dag


if __name__ == "__main__":
    main()
