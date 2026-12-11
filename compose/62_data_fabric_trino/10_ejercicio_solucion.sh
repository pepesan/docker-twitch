#!/bin/bash
# Solución del ejercicio 62: por tipo de licencia, contribuyentes distintos e importe liquidado (tributos + urbanismo)
set -e
cd "$(dirname "$0")"
docker compose -p data_fabric exec -T trino trino --output-format ALIGNED --file /app/scripts/ejercicio_solucion.sql
