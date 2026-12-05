#!/bin/bash
# Consulta federada: une ventas (PostgreSQL) y logística (MySQL) en una sola SQL
set -e
cd "$(dirname "$0")"
docker compose -p data_fabric exec -T trino trino --output-format ALIGNED --file /app/scripts/consultas_federadas.sql
