"""
Add common components for the Service ping DAGs
"""
from datetime import date, datetime, timedelta

from airflow.contrib.operators.kubernetes_pod_operator import KubernetesPodOperator
from airflow_utils import (
    DATA_IMAGE,
    clone_repo_cmd,
    gitlab_defaults,
    gitlab_pod_env_vars,
    slack_failed_task,
)
from kube_secrets import (
    GITLAB_ANALYTICS_PRIVATE_TOKEN,
    SNOWFLAKE_ACCOUNT,
    SNOWFLAKE_LOAD_PASSWORD,
    SNOWFLAKE_LOAD_ROLE,
    SNOWFLAKE_LOAD_USER,
    SNOWFLAKE_PASSWORD,
    SNOWFLAKE_USER,
)
from kubernetes_helpers import get_affinity, get_toleration

service_ping_default_args = {
    "depends_on_past": False,
    "on_failure_callback": slack_failed_task,
    "owner": "airflow",
    "retries": 0,
    "start_date": datetime(2020, 6, 7),
    "dagrun_timeout": timedelta(hours=8),
}

service_ping_dag_secrets = [
    SNOWFLAKE_ACCOUNT,
    SNOWFLAKE_LOAD_ROLE,
    SNOWFLAKE_LOAD_USER,
    SNOWFLAKE_LOAD_PASSWORD,
    SNOWFLAKE_PASSWORD,
    SNOWFLAKE_USER,
    GITLAB_ANALYTICS_PRIVATE_TOKEN,
]

service_ping_default_pod_env_vars = {
    "RUN_DATE": "{{ next_ds }}",
    "SNOWFLAKE_SYSADMIN_ROLE": "TRANSFORMER",
    "SNOWFLAKE_LOAD_WAREHOUSE": "USAGE_PING",
}

service_ping_dag_config = {
    "base_run_command": "cd analytics/extract/saas_usage_ping/ && python3 namespace_metrics_calculation.py run",
    "saas_usage_ping": {
        "NUMBER_OF_TASKS": 30,
        "DAG_NAME": "saas_usage_ping",
        "DAG_DESCRIPTION": (
            "This DAG run to calculate 2 types of metrics: "
            "1) instance_combined_metrics and "
            "2) instance_namespace_metrics "
        ),
        "task_name": "saas-namespace-usage-ping-chunk",
        "task_name_usage_ping": "saas-instance-usage-ping-combined-metrics",
        "affinity": {"usage_ping": "extraction", "namespace": "extraction_highmem"},
        "toleration": {"usage_ping": "extraction", "namespace": "extraction_highmem"},
    },
    "internal_events_namespace_metrics": {
        "NUMBER_OF_TASKS": 30,
        "DAG_NAME": "internal_events_namespace_metrics",
        "DAG_DESCRIPTION": "This DAG run to calculate metrics: Internal events namespace metrics",
        "task_name": "internal-event-namespace-usage-ping-chunk",
        "affinity": {"namespace": "extraction_highmem"},
        "toleration": {"namespace": "extraction_highmem"},
    },
    "saas_usage_ping_backfill": {
        "DAG_NAME": "saas_usage_ping_backfill",
        "DAG_DESCRIPTION": (
            "This DAG runs on demand to do a backfill "
            "for namespace metrics. "
            "In order to have this DAG run properly, "
            "the variable NAMESPACE_BACKFILL_VAR should be filled"
        ),
        "task_name": "namespace",
        "run_command": "cd analytics/extract/saas_usage_ping/ && python3 namespace_metrics_calculation.py backfill",
        "affinity": {"namespace": "extraction_highmem"},
        "toleration": {"namespace": "extraction_highmem"},
    },
    "internal_events_namespace_metrics_backfill": {
        "DAG_NAME": "internal_events_namespace_metrics_backfill",
        "DAG_DESCRIPTION": (
            "This DAG runs on demand to do a backfill "
            "for internal_events_namespace_metrics_backfill metrics. "
            "In order to have this DAG run properly, "
            "the variable NAMESPACE_BACKFILL_VAR should be filled"
        ),
        "task_name": "internal_events_backfill",
        "run_command": "cd analytics/extract/saas_usage_ping/ && python3 namespace_metrics_calculation.py backfill",
        "affinity": {"namespace": "extraction_highmem"},
        "toleration": {"namespace": "extraction_highmem"},
    },
}


def get_service_ping_task_name(
    metrics_type: str, current_chunk: int, number_of_tasks: int
) -> str:
    """
    Generate task name
    """

    return f"{service_ping_dag_config[metrics_type]['task_name']}-{current_chunk:02}-{number_of_tasks:02}"


def generate_service_ping_command(
    metrics_type: str, chunk_no: int, number_of_tasks: int
):
    """
    Generate command to run instance_namespace_metrics (per chunk)
    """
    full_run_command = f"{service_ping_dag_config['base_run_command']} --ping_date=$RUN_DATE --chunk_no={chunk_no} --number_of_tasks={number_of_tasks} --metrics_type={metrics_type}"
    return f"""{clone_repo_cmd} && {full_run_command}"""


def generate_namespace_task(
    dag, metrics_type: str, current_chunk: int, number_of_tasks: int
) -> KubernetesPodOperator:
    """
    Generate tasks for namespace
    """
    task_id = task_name = get_service_ping_task_name(
        metrics_type=metrics_type,
        current_chunk=current_chunk,
        number_of_tasks=number_of_tasks,
    )

    command = generate_service_ping_command(
        metrics_type=metrics_type,
        chunk_no=current_chunk,
        number_of_tasks=number_of_tasks,
    )

    pod_env_vars = {**gitlab_pod_env_vars, **service_ping_default_pod_env_vars}

    return KubernetesPodOperator(
        **gitlab_defaults,
        image=DATA_IMAGE,
        task_id=task_id,
        name=task_name,
        secrets=service_ping_dag_secrets,
        env_vars=pod_env_vars,
        arguments=[command],
        dag=dag,
        retries=3,
        affinity=get_affinity(
            service_ping_dag_config[metrics_type]["affinity"]["namespace"]
        ),
        tolerations=get_toleration(
            service_ping_dag_config[metrics_type]["toleration"]["namespace"]
        ),
    )


# Backfill routines
def get_backfill_command(metrics_type: str):
    """
    Namespace, Group, Project, User Level Usage Ping
    Generate execution command to call Python code
    """
    cmd = f"""
            {clone_repo_cmd} &&
            {service_ping_dag_config[metrics_type]["run_command"]} --ping_date=$RUN_DATE --namespace_metrics_filter=$METRICS --metrics_type={metrics_type}
        """
    return cmd


def date_to_str(input_date: date) -> str:
    """
    Convert date to string to assign it to DAG name
    """
    return input_date.strftime("%Y%m%d")


def get_backfill_task_name(metrics_type: str, run_date: date) -> str:
    """
    Generate task name
    """
    start_monday = date_to_str(input_date=run_date)
    return f"{service_ping_dag_config[metrics_type]['task_name']}-{start_monday}"


def get_run_dates(start: date, end: date) -> list:
    """
    Generate date range for loop to create tasks
    """
    res = []
    curr_date = start

    while curr_date < end:
        res.append(curr_date.date())

        curr_date += timedelta(days=7)

    return res


def get_monday(day: datetime):
    """
    Get Monday from the input day
    """
    res = day - timedelta(days=day.weekday())

    return res


def get_date(parameters, date_param: str) -> datetime:
    """
    Get starting date (Monday in this case)
    Convert date str to date type,
    used when user passes in airflow backfill date params as string
    """
    res = parameters.get(date_param)

    return datetime.strptime(res, "%Y-%m-%d")


def generate_backfill_task(dag, metrics_type: str, metrics, run_date: date) -> None:

    """
    Generate tasks for back-filling DAG start from Monday,
    as the original pipeline run on Monday
    """

    pod_env_vars = service_ping_default_pod_env_vars
    # override default parameters
    pod_env_vars["RUN_DATE"] = run_date.isoformat()
    pod_env_vars["METRICS"] = metrics

    pod_env_vars = {**gitlab_pod_env_vars, **pod_env_vars}

    task_id = task_name = get_backfill_task_name(
        metrics_type=metrics_type, run_date=run_date
    )

    command = get_backfill_command(metrics_type=metrics_type)

    return KubernetesPodOperator(
        **gitlab_defaults,
        image=DATA_IMAGE,
        task_id=task_id,
        name=task_name,
        secrets=service_ping_dag_secrets,
        env_vars=pod_env_vars,
        arguments=[command],
        affinity=get_affinity("extraction_highmem"),
        tolerations=get_toleration("extraction_highmem"),
        dag=dag,
    )
