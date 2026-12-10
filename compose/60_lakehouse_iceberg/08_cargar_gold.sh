#!/bin/bash
# Tarea Spark de la capa gold: recaudación mensual por distrito y canal, a partir de silver.
# Requiere ./06_cargar_silver.sh.
set -e
cd "$(dirname "$0")"
. ./comprobar_lakehouse.sh

docker compose -p lakehouse_iceberg --profile jobs run --rm spark \
  /opt/spark/bin/spark-submit --master spark://spark-master:7077 /app/scripts/lakehouse_iceberg.py gold 2> >(grep -v -E 'incubator|sun.security.action|SLF4J|Unable to|Setting default log level|To adjust logging level|^Time taken|^ Container ' >&2)
echo "Capa gold lista en s3://lakehouse/warehouse. Siguiente: ./09_ver_gold.sh"
