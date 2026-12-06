#!/bin/bash
# Genera las fuentes por lotes (contribuyentes del padrón y pagos de ventanilla) en ./volumes/landing/batch
set -e
cd "$(dirname "$0")"
docker compose -p hibrida_63 --profile jobs run --rm spark python3 /app/scripts/generar_batch.py
