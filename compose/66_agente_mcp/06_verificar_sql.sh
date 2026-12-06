#!/bin/bash
# Respuestas de referencia en SQL, para comparar con las del agente
set -e
cd "$(dirname "$0")"
docker compose -p agente_mcp exec -T dw_postgres psql -U dw -d dw_ventas < scripts/verificar.sql
