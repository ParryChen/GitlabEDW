"""
internal_events_namespace_metrics.py is responsible for orchestrating:
- Internal events namespace metrics
"""
from airflow import DAG
from airflow.contrib.operators.kubernetes_pod_operator import KubernetesPodOperator
from airflow.operators.dummy_operator import DummyOperator
from airflow_utils import (
    DATA_IMAGE,
    clone_repo_cmd,
    generate_namespace_task,
    gitlab_defaults,
    gitlab_pod_env_vars,
    service_ping_dag_config,
    service_ping_dag_secrets,
    service_ping_default_args,
    service_ping_default_pod_env_vars,
)
from kubernetes_helpers import get_affinity, get_toleration

metrics_type = "internal_events_namespace_metrics"
config = service_ping_dag_config[metrics_type]
NUMBER_OF_TASKS = config["NUMBER_OF_TASKS"]
pod_env_vars = {**gitlab_pod_env_vars, **service_ping_default_pod_env_vars}

dag = DAG(
    config["DAG_NAME"],
    default_args=service_ping_default_args,
    concurrency=5,
    description=config["DAG_DESCRIPTION"],
    schedule_interval="0 9 * * 1",
    catchup=False,
)


# Instance Level Usage Ping
internal_events_filter_upload_cmd = f"""
    {clone_repo_cmd} &&
    cd analytics/extract/saas_usage_ping/ &&
    python3 internal_events_filter_upload.py run
"""

internal_events_filter_upload = KubernetesPodOperator(
    **gitlab_defaults,
    image=DATA_IMAGE,
    task_id="internal_events_filter_upload",
    name="internal_events_filter_upload",
    secrets=service_ping_dag_secrets,
    env_vars=pod_env_vars,
    arguments=[internal_events_filter_upload_cmd],
    affinity=get_affinity(config["affinity"]["namespace"]),
    tolerations=get_toleration(config["toleration"]["namespace"]),
    dag=dag,
)

dummy_start_namespace = DummyOperator(task_id=f"start_{config['task_name']}", dag=dag)
dummy_start_namespace >> internal_events_filter_upload

for i in range(1, NUMBER_OF_TASKS + 1):
    dummy_start_namespace >> generate_namespace_task(
        metrics_type=metrics_type,
        dag=dag,
        current_chunk=i,
        number_of_tasks=NUMBER_OF_TASKS,
    )
