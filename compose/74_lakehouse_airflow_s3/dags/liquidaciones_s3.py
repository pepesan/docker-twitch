"""DAG diario: PostgreSQL (origen) -> bronze -> validación -> silver -> gold, en S3 (Garage) con Spark.

Las tareas bronze, validar_bronze y silver lanzan spark-submit con BashOperator. La tarea gold usa
SparkSubmitOperator (proveedor apache-spark), que lanza el mismo tipo de trabajo contra el master
spark://spark-master:7077 en modo cliente.
La fecha se toma de la configuración de la ejecución (fecha) o, si no existe, de la fecha lógica (ds).
La configuración puede traer desde=<tarea> y hasta=<tarea> (bronze, validar_bronze, silver o gold): solo se
ejecutan las tareas del rango; las demás quedan omitidas. Sin ellos, se ejecuta el DAG completo.
"""

from datetime import datetime

from airflow.providers.apache.spark.operators.spark_submit import SparkSubmitOperator
from airflow.providers.standard.operators.bash import BashOperator
from airflow.providers.standard.operators.python import ShortCircuitOperator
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


ORDEN = ["bronze", "validar_bronze", "silver", "gold"]


def rango(tarea: str) -> str:
    """Plantilla que sale con código 99 (tarea omitida) si la tarea queda fuera de desde/hasta."""
    return (
        "{% set orden = ['bronze', 'validar_bronze', 'silver', 'gold'] %}"
        "{% set desde = dag_run.conf.get('desde', 'bronze') %}"
        "{% set hasta = dag_run.conf.get('hasta', 'gold') %}"
        f"{{% if orden.index('{tarea}') < orden.index(desde) or orden.index('{tarea}') > orden.index(hasta) %}}"
        "exit 99; {% endif %}"
    )


def job(nombre: str, tarea: str) -> str:
    return rango(tarea) + SPARK_SUBMIT + f"/opt/airflow/jobs/{nombre}.py {FECHA}"


def _en_rango(tarea: str):
    """Comprobación para ShortCircuit: True si la tarea está entre desde y hasta de la configuración."""

    def _comprobar(**context) -> bool:
        conf = context["dag_run"].conf or {}
        desde = ORDEN.index(conf.get("desde", ORDEN[0]))
        hasta = ORDEN.index(conf.get("hasta", ORDEN[-1]))
        return desde <= ORDEN.index(tarea) <= hasta

    return _comprobar


with DAG(
    dag_id="liquidaciones_s3",
    description="Liquidaciones: origen PostgreSQL -> bronze -> silver -> gold en S3 (Garage) con Spark",
    schedule=None,  # ejecución manual con parámetro fecha (ver 12_ejecutar_dag.sh)
    start_date=datetime(2026, 4, 1),
    catchup=False,
    tags=["laboratorio", "lakehouse"],
) as dag:
    # bronze, validar_bronze y silver deciden en su propio comando si están en el rango (código 99 = omitida).
    # none_failed deja que la cadena siga cuando una tarea anterior se ha omitido, pero no si ha fallado.
    bronze = BashOperator(task_id="bronze", bash_command=job("bronze", "bronze"), trigger_rule="none_failed")
    validar = BashOperator(
        task_id="validar_bronze", bash_command=job("validar", "validar_bronze"), trigger_rule="none_failed"
    )
    silver = BashOperator(task_id="silver", bash_command=job("silver", "silver"), trigger_rule="none_failed")
    # SparkSubmitOperator no tiene skip_on_exit_code: gold lleva una comprobación delante.
    g_gold = ShortCircuitOperator(
        task_id="en_rango_gold",
        python_callable=_en_rango("gold"),
        trigger_rule="none_failed",
        ignore_downstream_trigger_rules=False,
    )
    gold = SparkSubmitOperator(
        task_id="gold",
        application="/opt/airflow/jobs/gold.py",
        application_args=[FECHA],
        name="gold_recaudacion",
        deploy_mode="client",
        conn_id="spark_default",
        conf=CONF_SPARK,
    )

    bronze >> validar >> silver >> g_gold >> gold
