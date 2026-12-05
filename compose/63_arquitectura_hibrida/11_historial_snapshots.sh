#!/bin/bash
# Instantánea vigente de cada tabla del lago (lo que el catálogo Nessie devuelve para `.snapshots`)
set -e
cd "$(dirname "$0")"
docker compose -p hibrida_63 --profile jobs run --rm spark \
  /opt/spark/bin/spark-submit /app/scripts/historial_snapshots.py
