#!/bin/bash
# Genera las fuentes por lotes (contribuyentes del padrón y pagos de ventanilla) en ./volumes/landing/batch
# y las publica como tablas Iceberg lh.landing.* en Nessie (versionadas, visibles en su interfaz web).
set -e
cd "$(dirname "$0")"
docker compose -p hibrida_63 --profile jobs run --rm spark python3 /app/scripts/generar_batch.py
docker compose -p hibrida_63 --profile jobs run --rm spark \
  /opt/spark/bin/spark-submit /app/scripts/publicar_landing.py batch
