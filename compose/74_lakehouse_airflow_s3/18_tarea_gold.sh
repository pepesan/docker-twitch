#!/bin/bash
# Carga la capa gold: recaudación diaria por distrito y tributo.
# Ejecuta solo la tarea gold del DAG liquidaciones_s3 (airflow tasks test), sin ejecutar el resto.
# Requiere ./16_tarea_silver.sh. Uso: ./18_tarea_gold.sh [AAAA-MM-DD]
set -e
cd "$(dirname "$0")"
FECHA=${1:-2026-04-01}
docker compose exec -T airflow-scheduler airflow tasks test liquidaciones_s3 gold "${FECHA}T00:00:00+00:00"
