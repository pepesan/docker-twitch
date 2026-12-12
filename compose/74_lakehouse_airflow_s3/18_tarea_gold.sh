#!/bin/bash
# Carga la capa gold: recaudación diaria por distrito y tributo.
# Ejecuta el DAG liquidaciones_s3 hasta gold, visible en la UI de Airflow. Por defecto es el DAG completo;
# con desde=gold ejecuta solo gold. Uso: ./18_tarea_gold.sh [AAAA-MM-DD] [desde]
set -e
cd "$(dirname "$0")"
FECHA=${1:-2026-04-01}
./12_ejecutar_dag.sh "$FECHA" "${2:-}" gold
