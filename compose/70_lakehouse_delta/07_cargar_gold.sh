#!/bin/bash
# Tarea Spark de la capa gold: recaudación mensual por distrito y canal, a partir de silver.
# Requiere ./06_cargar_silver.sh.
set -e
cd "$(dirname "$0")"
docker compose -p lakehouse_delta --profile jobs run --rm spark \
  /opt/spark/bin/spark-submit --master spark://spark-master:7077 /app/scripts/lakehouse_delta.py gold
echo "Capa gold lista."
