#!/bin/bash
# Tarea Spark de la capa bronze: carga los CSV de volumes/raw tal cual llegan (todo como texto, en Parquet).
# Requiere ./04_generar_datos.sh.
set -e
cd "$(dirname "$0")"
docker compose -p lakehouse_hudi --profile jobs run --rm spark \
  /opt/spark/bin/spark-submit --master spark://spark-master:7077 /app/scripts/lakehouse_hudi.py bronze
echo "Capa bronze lista."
