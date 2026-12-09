#!/bin/bash
# Tarea Spark de la capa silver: tipos correctos (commit inicial), evolución de esquema, upsert del día 2 y viaje en el tiempo.
# Requiere ./05_cargar_bronze.sh.
set -e
cd "$(dirname "$0")"
docker compose -p lakehouse_hudi --profile jobs run --rm spark \
  /opt/spark/bin/spark-submit --master spark://spark-master:7077 /app/scripts/lakehouse_hudi.py silver
echo "Capa silver lista."
