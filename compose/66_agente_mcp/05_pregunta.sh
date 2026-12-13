#!/bin/bash
# Hace una pregunta al agente. Uso: ./05_pregunta.sh "¿Cuál fue el importe total de la región Sur?"
set -e
cd "$(dirname "$0")"
[ -n "$1" ] || { echo "Uso: $0 \"pregunta\""; exit 1; }
docker compose --profile jobs run --rm -T agente python /app/scripts/agente.py "$@"
