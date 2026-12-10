#!/bin/bash
# Muestra el contenido de la capa bronze: lee las tablas Parquet del warehouse con Spark y las imprime.
# Parquet no se puede abrir desde Garage UI; esta tarea lo hace. Requiere la capa ya cargada.
set -e
cd "$(dirname "$0")"
. ./comprobar_lakehouse.sh

docker compose -p lakehouse_iceberg --profile jobs run --rm spark \
  /opt/spark/bin/spark-submit --master spark://spark-master:7077 /app/scripts/ver_capa.py bronze 2> >(grep -v -E 'incubator|sun.security.action|SLF4J|Unable to|Setting default log level|To adjust logging level|^Time taken|^ Container ' >&2)
