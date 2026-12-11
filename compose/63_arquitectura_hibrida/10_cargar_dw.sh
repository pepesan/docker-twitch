#!/bin/bash
# Carga completa de la capa gold en el DW PostgreSQL (transacción única).
set -e
cd "$(dirname "$0")"
docker compose -p hibrida_63 --profile jobs run --rm spark \
  /opt/venv/bin/python /app/scripts/cargar_dw.py
