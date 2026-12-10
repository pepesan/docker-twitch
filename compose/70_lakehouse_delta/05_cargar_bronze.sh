#!/bin/bash
# Tarea Spark de la capa bronze: carga los CSV de volumes/raw tal cual llegan (todo como texto).
# Requiere ./04_generar_datos.sh.
set -e
cd "$(dirname "$0")"
. ./comprobar_lakehouse.sh
docker compose -p lakehouse_delta --profile jobs run --rm spark \
  /opt/spark/bin/spark-submit --master spark://spark-master:7077 /app/scripts/lakehouse_delta.py bronze 2> >(grep -v -E 'incubator|sun.security.action|SLF4J' >&2)
echo "Capa bronze lista."
