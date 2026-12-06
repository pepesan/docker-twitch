#!/bin/bash
# Ejecuta las consultas analíticas de scripts/consultas_olap.sql sobre el DW
set -e
cd "$(dirname "$0")"
docker compose -p data_warehouse exec -T dw_postgres \
  psql -U dw -d dw_ayuntamiento -v ON_ERROR_STOP=1 < scripts/consultas_olap.sql
