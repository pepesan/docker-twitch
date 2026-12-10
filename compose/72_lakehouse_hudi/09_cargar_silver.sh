#!/bin/bash
# Tarea Spark de la capa silver: tipos correctos (commit inicial), evolución de esquema, upsert del día 2 y viaje en el tiempo.
# Requiere ./07_cargar_bronze.sh.
set -e
cd "$(dirname "$0")"
docker compose -p lakehouse_hudi --profile jobs run --rm spark \
  /opt/spark/bin/spark-submit --master spark://spark-master:7077 /app/scripts/lakehouse_hudi.py silver 2> >(grep -v -E 'incubator|sun.security.action|SLF4J|Unable to|Setting default log level|To adjust logging level' >&2) | grep -v -E '^# WARNING: Unable'
echo "Capa silver lista."
