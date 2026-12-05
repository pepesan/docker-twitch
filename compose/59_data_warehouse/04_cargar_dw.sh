#!/bin/bash
# Ejecuta el ETL: extrae del OLTP (MySQL), transforma y recarga el DW (PostgreSQL).
# Es idempotente: se puede ejecutar tantas veces como haga falta.
set -e
cd "$(dirname "$0")"
docker compose -p data_warehouse --profile etl run --rm --build etl
