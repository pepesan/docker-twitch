#!/bin/bash
# Consulta federada: une tributos (PostgreSQL) y urbanismo (MySQL) en una sola SQL
set -e
cd "$(dirname "$0")"
docker compose -p data_fabric exec -T trino trino --output-format ALIGNED --file /app/scripts/consultas_federadas.sql
