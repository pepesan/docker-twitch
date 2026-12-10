#!/bin/bash
# Tarea Spark de la capa gold: recaudación mensual por distrito y canal, a partir de silver.
# Requiere ./09_cargar_silver.sh.
set -e
cd "$(dirname "$0")"
docker compose -p lakehouse_hudi --profile jobs run --rm spark \
  /opt/spark/bin/spark-submit --master spark://spark-master:7077 /app/scripts/lakehouse_hudi.py gold 2> >(grep -v -E 'incubator|sun.security.action|SLF4J|Unable to|Setting default log level|To adjust logging level' >&2) | grep -v -E '^# WARNING: Unable'
echo "Capa gold lista."
