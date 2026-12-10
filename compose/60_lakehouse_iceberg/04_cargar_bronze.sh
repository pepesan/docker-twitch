#!/bin/bash
# Tarea Spark de la capa bronze: carga los CSV de volumes/raw en lh.bronze tal cual llegan (todo como texto).
# Requiere ./01_launch.sh y ./03_generar_datos.sh.
set -e
cd "$(dirname "$0")"
. ./comprobar_lakehouse.sh

if [ ! -f volumes/raw/liquidaciones_dia1.csv ]; then
  echo "Faltan los CSV de origen en ./volumes/raw. Ejecute antes ./03_generar_datos.sh" >&2
  exit 1
fi

docker compose -p lakehouse_iceberg --profile jobs run --rm spark \
  /opt/spark/bin/spark-submit --master spark://spark-master:7077 /app/scripts/lakehouse_iceberg.py bronze 2> >(grep -v -E 'incubator|sun.security.action|SLF4J|Unable to|Setting default log level|To adjust logging level|^Time taken|^ Container ' >&2)
echo "Capa bronze lista. Siguiente: ./05_ver_bronze.sh"
