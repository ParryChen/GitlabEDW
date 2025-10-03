import os
from datetime import datetime, timedelta

from airflow import DAG
from airflow.contrib.operators.kubernetes_pod_operator import KubernetesPodOperator
from airflow_utils import (
    DATA_IMAGE_3_10,
    clone_and_setup_extraction_cmd,
    gitlab_defaults,
    slack_failed_task,
    gitlab_pod_env_vars,
)
from kube_secrets import (
    SNOWFLAKE_ACCOUNT,
    SNOWFLAKE_LOAD_ROLE,
    SNOWFLAKE_LOAD_USER,
    SNOWFLAKE_LOAD_WAREHOUSE,
    SNOWFLAKE_LOAD_PASSWORD,
    SNOWFLAKE_PASSWORD,
    SNOWFLAKE_USER,
)
from kubernetes_helpers import get_affinity, get_toleration

# Load the env vars into a dict
env = os.environ.copy()
GIT_BRANCH = env["GIT_BRANCH"]

# Merge with common GitLab pod environment variables
pod_env_vars = {**gitlab_pod_env_vars}

# Define the secrets needed for Snowflake connection
secrets = [
    SNOWFLAKE_ACCOUNT,
    SNOWFLAKE_LOAD_ROLE,
    SNOWFLAKE_LOAD_USER,
    SNOWFLAKE_LOAD_WAREHOUSE,
    SNOWFLAKE_LOAD_PASSWORD,
    SNOWFLAKE_PASSWORD,
    SNOWFLAKE_USER,
]

default_args = {
    "depends_on_past": False,
    "on_failure_callback": slack_failed_task,
    "owner": "data-team",
    "retries": 1,
    "retry_delay": timedelta(minutes=1),
    "start_date": datetime(2025, 5, 26),
    "dagrun_timeout": timedelta(hours=1),
}

dag = DAG(
    "dummy_snowflake_extract",
    default_args=default_args,
    description="Dummy DAG to demonstrate Snowflake table querying",
    schedule_interval="None",
    catchup=False,
    tags=["snowflake", "analytics", "dummy", "example"],
)

dummy_cmd = f"""
    {clone_and_setup_extraction_cmd} &&
    python3 test_dummy_nsp/dummy_snowflake_extract.py
"""

user_metrics_task = KubernetesPodOperator(
    **gitlab_defaults,
    image=DATA_IMAGE_3_10,
    task_id="query-user-metrics",
    name="query-user-metrics",
    secrets=secrets,
    env_vars=pod_env_vars,
    arguments=[dummy_cmd],
    affinity=get_affinity("extraction"),
    tolerations=get_toleration("extraction"),
    dag=dag,
)

user_metrics_task
