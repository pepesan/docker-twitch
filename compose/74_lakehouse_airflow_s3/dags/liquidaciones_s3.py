"""DAG diario: PostgreSQL (origen) -> bronze -> validación -> silver -> gold, en S3 (Garage) con Spark.

Cada tarea lanza un spark-submit contra el master spark://spark-master:7077 en modo cliente.
La fecha se toma de la configuración de la ejecución (fecha) o, si no existe, de la fecha lógica (ds).
"""

from datetime import datetime

from airflow.providers.standard.operators.bash import BashOperator
from airflow.sdk import DAG

# Credenciales S3 de la clave de Garage, leídas del fichero montado (no van en el DAG)
SPARK_SUBMIT = (
    "set -a; . /opt/airflow/config/s3.env; set +a; "
    "/opt/spark/bin/spark-submit --master spark://spark-master:7077 "
    "--conf spark.driver.host=airflow-scheduler --conf spark.driver.bindAddress=0.0.0.0 "
    "--conf spark.hadoop.fs.s3a.access.key=$KEY_ID "
    "--conf spark.hadoop.fs.s3a.secret.key=$SECRET_KEY "
)
FECHA = "{{ dag_run.conf.get('fecha', ds) }}"


def job(nombre: str) -> str:
    return SPARK_SUBMIT + f"/opt/airflow/jobs/{nombre}.py {FECHA}"


with DAG(
    dag_id="liquidaciones_s3",
    description="Liquidaciones: origen PostgreSQL -> bronze -> silver -> gold en S3 (Garage) con Spark",
    schedule=None,  # ejecución manual con parámetro fecha (ver 10_ejecutar_dag.sh)
    start_date=datetime(2026, 4, 1),
    catchup=False,
    tags=["laboratorio", "lakehouse"],
) as dag:
    bronze = BashOperator(task_id="bronze", bash_command=job("bronze"))
    validar = BashOperator(task_id="validar_bronze", bash_command=job("validar"))
    silver = BashOperator(task_id="silver", bash_command=job("silver"))
    gold = BashOperator(task_id="gold", bash_command=job("gold"))

    bronze >> validar >> silver >> gold
