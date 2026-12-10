#!/bin/bash
# Carga la capa bronze: copia la partición de la fecha desde el origen PostgreSQL a Iceberg en Garage.
# Ejecuta solo la tarea bronze del DAG liquidaciones_s3 (airflow tasks test), sin ejecutar el resto.
# Requiere ./06_arrancar_stack.sh. Uso: ./13_tarea_bronze.sh [AAAA-MM-DD]
set -e
cd "$(dirname "$0")"
FECHA=${1:-2026-04-01}
docker compose exec -T airflow-scheduler airflow tasks test liquidaciones_s3 bronze "${FECHA}T00:00:00+00:00"
