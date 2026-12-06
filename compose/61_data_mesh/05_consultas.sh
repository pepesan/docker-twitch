#!/bin/bash
# Construye el producto de consumo (cruce de tributos y urbanismo) y lo muestra
set -e
cd "$(dirname "$0")"
docker compose -p data_mesh --profile jobs run --rm plataforma \
  python /app/scripts/plataforma_datos.py consumir
