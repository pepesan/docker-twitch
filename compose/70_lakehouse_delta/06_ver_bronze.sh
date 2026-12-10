#!/bin/bash
# Muestra la capa bronze: filas, tipos y primeras filas de cada tabla.
# Parquet no se puede abrir desde Garage UI: esta tarea lo lee con Spark. Requiere ./05_cargar_bronze.sh.
set -e
cd "$(dirname "$0")"
. ./comprobar_lakehouse.sh
docker compose -p lakehouse_delta --profile jobs run --rm spark \
  /opt/spark/bin/spark-submit --master spark://spark-master:7077 /app/scripts/ver_capa.py bronze 2> >(grep -v -E 'incubator|sun.security.action|SLF4J' >&2)
