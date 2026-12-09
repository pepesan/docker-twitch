#!/bin/bash
# Llamadas MCP directas al servidor del DW, sin modelo: lista herramientas, consultas correctas
# y consultas que el servidor o la base de datos rechazan. Uso: ./08_mcp_directo.sh
set -e
cd "$(dirname "$0")"
docker compose -p agente_mcp --profile jobs run --rm -T agente python /app/scripts/mcp_directo.py
