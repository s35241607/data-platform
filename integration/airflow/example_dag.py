"""
example_dag.py - Airflow DAG for dbt ERP DWH pipeline
=====================================================
This is an EXAMPLE DAG showing how to integrate with the data-platform project.
Adjust connection IDs and paths to match your Airflow environment.

Requirements:
  pip install apache-airflow-providers-dbt-cloud
  OR use BashOperator with dbt CLI

Connection to configure in Airflow UI:
  Conn ID: postgres_olap
  Type:    Postgres
  Host:    <your OLAP host>
  Schema:  dwh
  Login:   dbt
  Port:    5433
"""

from datetime import datetime, timedelta
from airflow import DAG
from airflow.operators.bash import BashOperator
from airflow.operators.empty import EmptyOperator
from airflow.utils.dates import days_ago

DBT_PROJECT_DIR = "/opt/data-platform/dbt"
DBT_PROFILES_DIR = "/opt/data-platform/dbt"

default_args = {
    "owner": "data-engineering",
    "retries": 2,
    "retry_delay": timedelta(minutes=5),
    "email_on_failure": True,
    "email": ["data-engineering@company.com"],
}

with DAG(
    dag_id="erp_dwh_dbt_pipeline",
    description="ERP DWH dbt pipeline: staging → dimensions → facts",
    schedule_interval="0 2 * * *",   # daily at 02:00
    start_date=days_ago(1),
    catchup=False,
    default_args=default_args,
    tags=["dbt", "erp", "dwh"],
) as dag:

    start = EmptyOperator(task_id="start")
    end = EmptyOperator(task_id="end")

    # ── dbt deps (install packages) ──────────────────────────────
    dbt_deps = BashOperator(
        task_id="dbt_deps",
        bash_command=f"cd {DBT_PROJECT_DIR} && dbt deps --profiles-dir {DBT_PROFILES_DIR}",
    )

    # ── Staging layer ────────────────────────────────────────────
    dbt_staging = BashOperator(
        task_id="dbt_staging",
        bash_command=(
            f"cd {DBT_PROJECT_DIR} && "
            f"dbt run --profiles-dir {DBT_PROFILES_DIR} --select staging --target olap"
        ),
    )

    # ── Dimension layer ──────────────────────────────────────────
    dbt_dimensions = BashOperator(
        task_id="dbt_dimensions",
        bash_command=(
            f"cd {DBT_PROJECT_DIR} && "
            f"dbt run --profiles-dir {DBT_PROFILES_DIR} --select marts.dimensions --target olap"
        ),
    )

    # ── Fact layer ───────────────────────────────────────────────
    dbt_facts = BashOperator(
        task_id="dbt_facts",
        bash_command=(
            f"cd {DBT_PROJECT_DIR} && "
            f"dbt run --profiles-dir {DBT_PROFILES_DIR} --select marts.facts --target olap"
        ),
    )

    # ── dbt tests ────────────────────────────────────────────────
    dbt_test = BashOperator(
        task_id="dbt_test",
        bash_command=(
            f"cd {DBT_PROJECT_DIR} && "
            f"dbt test --profiles-dir {DBT_PROFILES_DIR} --target olap"
        ),
    )

    # ── DAG flow ─────────────────────────────────────────────────
    start >> dbt_deps >> dbt_staging >> dbt_dimensions >> dbt_facts >> dbt_test >> end
