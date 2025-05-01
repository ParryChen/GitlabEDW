import os
from datetime import datetime, timedelta

from airflow import DAG
from airflow.operators.python_operator import PythonOperator
from airflow.contrib.operators.kubernetes_pod_operator import KubernetesPodOperator
from airflow_utils import (
    DATA_IMAGE_3_10,
    clone_and_setup_extraction_cmd,
    gitlab_defaults,
    gitlab_pod_env_vars,
    slack_failed_task,
)
from kube_secrets import (
    ECOSYSTEMS_API_KEY,
    SNOWFLAKE_ACCOUNT,
    SNOWFLAKE_LOAD_PASSWORD,
    SNOWFLAKE_LOAD_ROLE,
    SNOWFLAKE_LOAD_USER,
    SNOWFLAKE_LOAD_WAREHOUSE,
)
from kubernetes_helpers import get_affinity, get_toleration

# This function will intentionally fail with a descriptive error message
def intentional_failure(**kwargs):
    """
    This function will intentionally raise an exception to test the Slack failure messages.
    The error message is designed to mimic a real Snowflake error for testing purposes.
    """
    # You can modify this error message to test different formats
    raise Exception(
        "OperationalError: (snowflake.connector.errors.OperationalError) 250001: "
        "SQL execution error: Warehouse ANALYTICS_WH suspended due to inactivity. "
        "Query queued for resume; will continue once resumed.\n\n"
        "Error occurred while executing query: SELECT * FROM raw_data.ecosystems_data"
    )

env = os.environ.copy()
pod_env_vars = {**gitlab_pod_env_vars, **{}}

default_args = {
    "depends_on_past": False,
    "on_failure_callback": slack_failed_task,  # This will trigger your Slack notification
    "owner": "airflow",
    "retries": 0,  # Set to 0 to ensure it fails immediately for testing
    "retry_delay": timedelta(minutes=1),
    "sla": timedelta(hours=24),
    "sla_miss_callback": slack_failed_task,
    "start_date": datetime(2025, 3, 3),
}

dag = DAG(
    "test_slack_alerts",
    default_args=default_args,
    schedule_interval=None,  # Set to None for manual triggering only
    concurrency=1,
    catchup=False,
)

# Simple Python task that will fail to test Slack alerts
test_failure_task = PythonOperator(
    task_id="test_failure_task",
    python_callable=intentional_failure,
    provide_context=True,
    dag=dag,
)

# Kubernetes task that will fail - alternatively you can use this instead
# if you prefer to test with a KubernetesPodOperator
test_k8s_failure = KubernetesPodOperator(
    **gitlab_defaults,
    image=DATA_IMAGE_3_10,
    task_id="test-k8s-failure",
    name="test-k8s-failure",
    secrets=[
        SNOWFLAKE_ACCOUNT,
        SNOWFLAKE_LOAD_ROLE,
        SNOWFLAKE_LOAD_USER,
        SNOWFLAKE_LOAD_WAREHOUSE,
        SNOWFLAKE_LOAD_PASSWORD,
        ECOSYSTEMS_API_KEY,
    ],
    env_vars={
        **pod_env_vars,
        "START_TIME": "{{ logical_date }}",
        "END_TIME": "{{ next_execution_date }}",
        "TEST_FAILURE": "true",  # Environment variable flag to trigger failure
    },
    affinity=get_affinity("extraction"),
    tolerations=get_toleration("extraction"),
    # Command modified to cause a controlled failure
    arguments=[f"{clone_and_setup_extraction_cmd} && python -c \"import sys; print('Intentional test failure for Slack alerts'); sys.exit(1)\""],
    dag=dag,
)

# Uncomment the line below if you want both tasks to run in sequence
# test_failure_task >> test_k8s_failure