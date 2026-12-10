"""DAG diario: PostgreSQL (origen) -> bronze -> validación -> silver -> gold, en S3 (Garage) con Spark.

Las tareas bronze, validar_bronze y silver lanzan spark-submit con BashOperator. La tarea gold usa
SparkSubmitOperator (proveedor apache-spark), que lanza el mismo tipo de trabajo contra el master
spark://spark-master:7077 en modo cliente.
La fecha se toma de la configuración de la ejecución (fecha) o, si no existe, de la fecha lógica (ds).
"""

from datetime import datetime

from airflow.providers.apache.spark.operators.spark_submit import SparkSubmitOperator
from airflow.providers.standard.operators.bash import BashOperator
from airflow.sdk import DAG


def _leer_s3_env() -> dict:
    """Lee KEY_ID y SECRET_KEY de la clave de Garage montada en el contenedor (no van en el DAG)."""
    datos = {}
    with open("/opt/airflow/config/s3.env") as f:
        for linea in f:
            clave, _, valor = linea.strip().partition("=")
            datos[clave] = valor
    return datos


_S3 = _leer_s3_env()
CONF_SPARK = {
    "spark.driver.host": "airflow-scheduler",
    "spark.driver.bindAddress": "0.0.0.0",
    "spark.hadoop.fs.s3a.access.key": _S3["KEY_ID"],
    "spark.hadoop.fs.s3a.secret.key": _S3["SECRET_KEY"],
}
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
    schedule=None,  # ejecución manual con parámetro fecha (ver 12_ejecutar_dag.sh)
    start_date=datetime(2026, 4, 1),
    catchup=False,
    tags=["laboratorio", "lakehouse"],
) as dag:
    bronze = BashOperator(task_id="bronze", bash_command=job("bronze"))
    validar = BashOperator(task_id="validar_bronze", bash_command=job("validar"))
    silver = BashOperator(task_id="silver", bash_command=job("silver"))
    gold = SparkSubmitOperator(
        task_id="gold",
        application="/opt/airflow/jobs/gold.py",
        application_args=[FECHA],
        name="gold_recaudacion",
        deploy_mode="client",
        conn_id="spark_default",
        conf=CONF_SPARK,
    )

    bronze >> validar >> silver >> gold
