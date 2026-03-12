import os
import sys
from datetime import datetime, timedelta

from airflow import DAG
from airflow.operators.python import PythonOperator
from airflow.providers.docker.operators.docker import DockerOperator
from docker.types import Mount

sys.path.append('/opt/airflow/src')

from insert_records import main

default_args = {
    'description':'DAG para orquestrar dados',
    'start_date':datetime(2026, 3, 11),
}

dag = DAG(
    dag_id="orquestrador_api_dbt_meteorologico",
    default_args=default_args,
    schedule_interval=timedelta(minutes=30),
    catchup=False,
)

with dag:
    task1 = PythonOperator(
        task_id="task_de_ingestao_de_dados",
        python_callable=main
    )
    
    task2 = DockerOperator(
         task_id='task_transformacao_de_dados',
         image='ghcr.io/dbt-labs/dbt-postgres:latest',
         command='run',
         working_dir='/usr/app/tachovendoai',
         mounts=[
             Mount(
                 source='/home/guiandkla/Projetos/tachovendoai/dbt',
                 target='/usr/app',
                 type='bind',
             ),
             Mount(
                 source='/home/guiandkla/Projetos/tachovendoai/docker/profiles',
                 target='/root/.dbt',
                 type='bind',
             ),
         ],
         environment={
             'POSTGRES_PASSWORD': os.environ.get('POSTGRES_PASSWORD', ''),
         },
         network_mode='my-network',
         docker_url='unix://var/run/docker.sock',
         auto_remove=True,
    )

    task1 >> task2