#!/bin/bash
# Ejecuta las consultas de scripts/consultas_lakehouse.sql sobre el catálogo Iceberg
set -e
cd "$(dirname "$0")"
. ./comprobar_lakehouse.sh
docker compose -p lakehouse_iceberg --profile jobs run --rm spark \
  /opt/spark/bin/spark-sql --master spark://spark-master:7077 --hiveconf hive.cli.print.header=true -f /app/scripts/consultas_lakehouse.sql
