#!/bin/bash
# Ejecuta las consultas de scripts/consultas_lakehouse.py sobre las tablas Hudi
set -e
cd "$(dirname "$0")"
docker compose -p lakehouse_hudi --profile jobs run --rm spark \
  /opt/spark/bin/spark-submit --master spark://spark-master:7077 /app/scripts/consultas_lakehouse.py 2> >(grep -v -E 'incubator|sun.security.action|SLF4J|Unable to|Setting default log level|To adjust logging level' >&2) | grep -v -E '^# WARNING: Unable'
