#!/bin/bash
# Solo reconstruye el lakehouse (sin regenerar los ficheros de origen)
set -e
cd "$(dirname "$0")"
docker compose -p lakehouse_iceberg --profile jobs run --rm spark \
  /opt/spark/bin/spark-submit /app/scripts/lakehouse_iceberg.py
