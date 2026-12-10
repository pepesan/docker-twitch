#!/bin/bash
# Tarea Spark de la capa silver: tipos correctos, evolución de esquema, MERGE del día 2 y viaje en el tiempo.
# Requiere ./05_cargar_bronze.sh.
set -e
cd "$(dirname "$0")"
. ./comprobar_lakehouse.sh
docker compose -p lakehouse_delta --profile jobs run --rm spark \
  /opt/spark/bin/spark-submit --master spark://spark-master:7077 /app/scripts/lakehouse_delta.py silver 2> >(grep -v -E 'incubator|sun.security.action|SLF4J' >&2)
echo "Capa silver lista."
