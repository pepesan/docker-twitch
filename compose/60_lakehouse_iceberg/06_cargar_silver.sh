#!/bin/bash
# Tarea Spark de la capa silver: tipos correctos desde bronze, evolución de esquema, MERGE del día 2
# y viaje en el tiempo sobre la instantánea inicial. Requiere ./04_cargar_bronze.sh.
set -e
cd "$(dirname "$0")"
. ./comprobar_lakehouse.sh

docker compose -p lakehouse_iceberg --profile jobs run --rm spark \
  /opt/spark/bin/spark-submit --master spark://spark-master:7077 /app/scripts/lakehouse_iceberg.py silver 2> >(grep -v -E 'incubator|sun.security.action|SLF4J|Unable to|Setting default log level|To adjust logging level|^Time taken|^ Container ' >&2)
echo "Capa silver lista. Siguiente: ./07_ver_silver.sh"
