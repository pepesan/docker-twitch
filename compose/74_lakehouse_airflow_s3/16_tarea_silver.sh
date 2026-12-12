#!/bin/bash
# Carga la capa silver: tipos normalizados y sin duplicados, sobrescribiendo la partición de la fecha.
# Ejecuta el DAG liquidaciones_s3 hasta silver, visible en la UI de Airflow. Por defecto empieza en bronze;
# con desde=silver ejecuta solo silver. Uso: ./16_tarea_silver.sh [AAAA-MM-DD] [desde]
set -e
cd "$(dirname "$0")"
FECHA=${1:-2026-04-01}
./12_ejecutar_dag.sh "$FECHA" "${2:-}" silver
