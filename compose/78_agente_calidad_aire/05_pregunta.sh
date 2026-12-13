#!/bin/bash
# Una pregunta libre al agente. Uso: ./05_pregunta.sh "¿Cuántos días de 2024 tuvo calidad mala la zona Donostialdea?"
# Requiere ./03_ingesta.sh.
set -e
cd "$(dirname "$0")"
[ -n "$1" ] || { echo "Uso: $0 \"pregunta\""; exit 1; }
docker compose --profile jobs run --rm agente python scripts/agente.py "$@"
