"""
internal_events_namespace_metrics.py is responsible for orchestrating:
- Internal events namespace metrics
"""
from airflow import DAG
from airflow.contrib.operators.kubernetes_pod_operator import KubernetesPodOperator
from airflow.operators.dummy_operator import DummyOperator
from airflow_utils import (
    generate_namespace_task,
    service_ping_dag_config,
    service_ping_default_args,
    clone_repo_cmd,
    gitlab_pod_env_vars,
    gitlab_defaults,
    service_ping_default_pod_env_vars,
    service_ping_dag_secrets,
    DATA_IMAGE,
)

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
internal_event_filter_upload_cmd = f"""
    {clone_repo_cmd} &&
    cd analytics/extract/saas_usage_ping/ &&
    python3 internal_events_namespace_metrics.py
"""

internal_event_filter_upload = KubernetesPodOperator(
    **gitlab_defaults,
    image=DATA_IMAGE,
    task_id=config["task_name_usage_ping"],
    name=config["task_name_usage_ping"],
    secrets=service_ping_dag_secrets,
    env_vars=pod_env_vars,
    arguments=[internal_event_filter_upload_cmd],
    affinity=get_affinity(config["affinity"]["usage_ping"]),
    tolerations=get_toleration(config["toleration"]["usage_ping"]),
    dag=dag,
)

dummy_start_namespace = DummyOperator(task_id=f"start_{config['task_name']}", dag=dag)
dummy_start_namespace >> internal_event_filter_upload

for i in range(1, NUMBER_OF_TASKS + 1):
    dummy_start_namespace >> generate_namespace_task(
        metrics_type=metrics_type,
        dag=dag,
        current_chunk=i,
        number_of_tasks=NUMBER_OF_TASKS,
    )
