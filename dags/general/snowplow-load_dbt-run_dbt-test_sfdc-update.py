import os
from datetime import datetime, timedelta

from airflow import DAG
from airflow.contrib.operators.kubernetes_pod_operator import KubernetesPodOperator
from airflow.contrib.kubernetes.secret import Secret

from ..secrets import *


# Load the env vars into a dict and set Secrets
env = os.environ.copy()
GIT_BRANCH = env["GIT_BRANCH"]
pod_env_vars = {
        "SNOWFLAKE_LOAD_DATABASE": RAW if GIT_BRANCH == "master" else f"{GIT_BRANCH}_RAW",
        "SNOWFLAKE_TRANSFORM_DATABASE": RAW if GIT_BRANCH == "master" else f"{GIT_BRANCH}_ANALYTICS",
}


# Default arguments for the DAG
default_args = {
    "owner": "airflow",
    "depends_on_past": False,
    "start_date": datetime(2019, 1, 1),
    "retries": 1,
    "catchup": False,
    "retry_delay": timedelta(minutes=1),
}

# Create the DAG
dag = DAG(
    "snowplow-load_dbt-run_dbt-test_sfdc-update", default_args=default_args, schedule_interval=timedelta(hours=6)
)

# Set the git command for the containers
git_cmd = f"git clone -b {GIT_BRANCH} --single-branch https://gitlab.com/gitlab-data/analytics.git --depth 1"

# Task 1
snowplow_load_cmd = f"""
    {git_cmd};
    python analytics/transform/util/execute_copy.py;
"""
snowplow_load = KubernetesPodOperator(
    image="registry.gitlab.com/gitlab-data/data-image/data-image:latest",
    task_id="snowplow-load",
    name="snowplow-load",
    secrets=[SNOWFLAKE_LOAD_USER, SNOWFLAKE_LOAD_PASSWORD, SNOWFLAKE_ACCOUNT],
    cmds=["/bin/bash", "-c"],
    arguments=[snowplow_load_cmd],
    namespace=env["NAMESPACE"],
    get_logs=True,
    is_delete_operator_pod=True,
    in_cluster=False if env["IN_CLUSTER"] == "False" else True,
    dag=dag,
)

# Task 2
dbt_run_cmd = f"""
    {git_cmd};
    cd analytics/transform/snowflake-dbt/;
    dbt deps --profiles-dir profile # install packages;
    dbt run --profiles-dir profile --target prod --exclude snapshots # run without snapshot models;
"""
dbt_run = KubernetesPodOperator(
    image="registry.gitlab.com/gitlab-data/data-image/data-image:latest",
    task_id="dbt-run",
    name="dbt-run",
    secrets=[
        SNOWFLAKE_ACCOUNT,
        SNOWFLAKE_USER,
        SNOWFLAKE_PASSWORD,
        SNOWFLAKE_TRANSFORM_ROLE,
        SNOWFLAKE_TRANSFORM_WAREHOUSE,
        SNOWFLAKE_TRANSFORM_SCHEMA,
    ],
    env_vars=pod_env_vars,
    cmds=["/bin/bash", "-c"],
    arguments=[dbt_run_cmd],
    namespace=env["NAMESPACE"],
    get_logs=True,
    is_delete_operator_pod=True,
    in_cluster=False if env["IN_CLUSTER"] == "False" else True,
    dag=dag,
)

# Task 3
dbt_test_cmd = f"""
    {git_cmd};
    cd analytics/transform/snowflake-dbt/;
    dbt test --profiles-dir profile --target prod;
"""
dbt_test = KubernetesPodOperator(
    image="registry.gitlab.com/gitlab-data/data-image/data-image:latest",
    task_id="dbt-test",
    name="dbt-test",
    secrets=[
        SNOWFLAKE_ACCOUNT,
        SNOWFLAKE_USER,
        SNOWFLAKE_PASSWORD,
        SNOWFLAKE_TRANSFORM_ROLE,
        SNOWFLAKE_TRANSFORM_WAREHOUSE,
        SNOWFLAKE_TRANSFORM_SCHEMA,
    ],
    env_vars=pod_env_vars,
    cmds=["/bin/bash", "-c"],
    arguments=[dbt_test_cmd],
    namespace=env["NAMESPACE"],
    get_logs=True,
    is_delete_operator_pod=True,
    in_cluster=False if env["IN_CLUSTER"] == "False" else True,
    dag=dag,
)

# Task 4
sfdc_update_cmd = f"""
    {git_cmd};
    python3 analytics/transform/sfdc_processor.py upload_hosts;
    python3 analytics/transform/sfdc_processor.py generate_accounts;
    python3 analytics/transform/sfdc_processor.py update_accounts;
"""
sfdc_update = KubernetesPodOperator(
    image="registry.gitlab.com/gitlab-data/data-image/data-image:latest",
    task_id="sfdc-update",
    name="sfdc-update",
    secrets=[
        SFDC_USERNAME,
        SFDC_PASSWORD,
        SFDC_SECURITY_TOKEN,
        SNOWFLAKE_ACCOUNT,
        SNOWFLAKE_PASSWORD,
        SNOWFLAKE_TRANSFORM_USER,
        SNOWFLAKE_TRANSFORM_ROLE,
        SNOWFLAKE_TRANSFORM_WAREHOUSE,
        SNOWFLAKE_TRANSFORM_SCHEMA,
    ],
    env_vars=pod_env_vars,
    cmds=["/bin/bash", "-c"],
    arguments=[sfdc_update_cmd],
    namespace=env["NAMESPACE"],
    get_logs=True,
    is_delete_operator_pod=True,
    in_cluster=False if env["IN_CLUSTER"] == "False" else True,
    dag=dag,
)

# Set dependencies
snowplow_load >> dbt_run >> dbt_test >> sfdc_update
