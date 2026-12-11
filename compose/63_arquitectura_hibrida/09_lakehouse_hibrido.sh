#!/bin/bash
# Ejecuta el pipeline Spark: bronze (lotes y streaming), silver y gold en Iceberg sobre Garage.
set -e
cd "$(dirname "$0")"
docker compose -p hibrida_63 --profile jobs run --rm spark \
  /opt/spark/bin/spark-submit /app/scripts/lakehouse_hibrido.py
