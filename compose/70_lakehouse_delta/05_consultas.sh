#!/bin/bash
# Ejecuta las consultas de scripts/consultas_lakehouse.sql sobre las tablas Delta (por ruta)
set -e
cd "$(dirname "$0")"
docker compose -p lakehouse_delta --profile jobs run --rm spark \
  /opt/spark/bin/spark-sql --master spark://spark-master:7077 -f /app/scripts/consultas_lakehouse.sql
