#!/bin/bash
# Valida bronze frente al origen: recuento, claves únicas, importes no negativos y nulos.
# Ejecuta solo la tarea validar_bronze del DAG liquidaciones_s3 (airflow tasks test), sin ejecutar el resto.
# Requiere ./13_tarea_bronze.sh. Uso: ./15_tarea_validar.sh [AAAA-MM-DD]
set -e
cd "$(dirname "$0")"
FECHA=${1:-2026-04-01}
docker compose exec -T airflow-scheduler airflow tasks test liquidaciones_s3 validar_bronze "${FECHA}T00:00:00+00:00"
