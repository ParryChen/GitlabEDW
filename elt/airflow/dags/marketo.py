from airflow import DAG
from airflow.operators.bash_operator import BashOperator
from datetime import datetime, timedelta


default_args = {
    'owner': 'airflow',
    'depends_on_past': False,
    'start_date': datetime(2015, 6, 1),
    'retries': 1,
    'retry_delay': timedelta(minutes=5),
}

with DAG('marketo', default_args=default_args) as dag:
    t1 = BashOperator(
        task_id='sleep',
        bash_command='sleep 5',
        dag=dag)

    dag >> t1


'''
.marketo_extract: &marketo_extract
  stage: extract
  <<: *job_definition
  script:
    - set_sql_instance_name
    - setup_cloudsqlproxy
    - using_proxy bash processes/mkto_processor.sh
    - stop_cloudsqlproxy
'''
