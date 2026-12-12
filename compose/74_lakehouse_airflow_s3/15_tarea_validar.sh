#!/bin/bash
# Valida bronze frente al origen: recuento, claves únicas, importes no negativos y nulos.
# Ejecuta el DAG liquidaciones_s3 hasta validar_bronze, visible en la UI de Airflow. Por defecto empieza en bronze;
# con desde=validar_bronze ejecuta solo la validación. Uso: ./15_tarea_validar.sh [AAAA-MM-DD] [desde]
set -e
cd "$(dirname "$0")"
FECHA=${1:-2026-04-01}
./12_ejecutar_dag.sh "$FECHA" "${2:-}" validar_bronze
