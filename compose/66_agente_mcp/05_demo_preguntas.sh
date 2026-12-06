#!/bin/bash
# Ejecuta las tres preguntas de demostración del agente (scripts/agente.py sin argumentos)
set -e
cd "$(dirname "$0")"
docker compose -p agente_mcp --profile jobs run --rm -T agente python /app/scripts/agente.py
