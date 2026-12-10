#!/bin/bash
# Carga la capa silver: tipos normalizados y sin duplicados, sobrescribiendo la partición de la fecha.
# Ejecuta solo la tarea silver del DAG liquidaciones_s3 (airflow tasks test), sin ejecutar el resto.
# Requiere ./14_tarea_validar.sh. Uso: ./15_tarea_silver.sh [AAAA-MM-DD]
set -e
cd "$(dirname "$0")"
FECHA=${1:-2026-04-01}
docker compose exec -T airflow-scheduler airflow tasks test liquidaciones_s3 silver "${FECHA}T00:00:00+00:00"
