#!/bin/bash
# Ejecuta las consultas de scripts/consultas_lakehouse.sql sobre el catálogo Iceberg
set -e
cd "$(dirname "$0")"
docker compose -p lakehouse_iceberg --profile jobs run --rm spark \
  /opt/spark/bin/spark-sql -f /app/scripts/consultas_lakehouse.sql
