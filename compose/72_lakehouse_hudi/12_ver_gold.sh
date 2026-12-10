#!/bin/bash
# Muestra la capa gold (Hudi): la recaudación mensual completa.
# Parquet y Hudi no se pueden abrir desde Garage UI: esta tarea los lee con Spark. Requiere ./11_cargar_gold.sh.
set -e
cd "$(dirname "$0")"
docker compose -p lakehouse_hudi --profile jobs run --rm spark \
  /opt/spark/bin/spark-submit --master spark://spark-master:7077 /app/scripts/ver_capa.py gold 2> >(grep -v -E 'incubator|sun.security.action|SLF4J|Unable to|Setting default log level|To adjust logging level' >&2) | grep -v -E '^# WARNING: Unable'
