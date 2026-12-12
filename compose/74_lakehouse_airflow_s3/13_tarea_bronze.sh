#!/bin/bash
# Carga la capa bronze: copia la partición de la fecha desde el origen PostgreSQL a Iceberg en Garage.
# Lanza una ejecución del DAG liquidaciones_s3 hasta bronze (hasta=bronze): la ejecución queda visible en la UI
# de Airflow y las tareas siguientes salen omitidas. Requiere ./06_arrancar_stack.sh. Uso: ./13_tarea_bronze.sh [AAAA-MM-DD]
set -e
cd "$(dirname "$0")"
FECHA=${1:-2026-04-01}
./12_ejecutar_dag.sh "$FECHA" bronze bronze
