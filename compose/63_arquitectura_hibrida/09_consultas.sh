#!/bin/bash
# Consultas analíticas sobre el DW (scripts/consultas_dw.sql)
set -e
cd "$(dirname "$0")"
docker compose -p hibrida_63 exec -T dw_postgres psql -U dw -d dw_ayuntamiento < scripts/consultas_dw.sql
