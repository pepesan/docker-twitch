#!/bin/bash
# Valida los contratos de producto de datos contra las fuentes reales.
# Variable opcional REFERENCIA=AAAA-MM-DD para fijar la fecha de referencia del SLA.
set -e
cd "$(dirname "$0")"
docker compose -p data_mesh --profile jobs run --rm plataforma \
  python /app/scripts/plataforma_datos.py validar
