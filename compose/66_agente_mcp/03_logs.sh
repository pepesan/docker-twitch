#!/bin/bash
# Uso: ./03_logs.sh [servicio]. Sin argumento muestra todos los servicios.
cd "$(dirname "$0")"
docker compose -p agente_mcp logs -f --tail=100 "$@"
