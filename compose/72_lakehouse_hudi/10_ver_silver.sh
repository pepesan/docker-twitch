#!/bin/bash
# Muestra la capa silver (Hudi): filas, tipos y primeras filas, con la columna canal_pago.
# Parquet y Hudi no se pueden abrir desde Garage UI: esta tarea los lee con Spark. Requiere ./09_cargar_silver.sh.
set -e
cd "$(dirname "$0")"
docker compose -p lakehouse_hudi --profile jobs run --rm spark \
  /opt/spark/bin/spark-submit --master spark://spark-master:7077 /app/scripts/ver_capa.py silver 2> >(grep -v -E 'incubator|sun.security.action|SLF4J|Unable to|Setting default log level|To adjust logging level' >&2) | grep -v -E '^# WARNING: Unable'
