#!/bin/bash
# Prueba los tres servidores LSP sobre los proyectos de ejemplo. Uso: ./02_probar_lsp.sh [python|ts|java|todos]
set -e
cd "$(dirname "$0")"
docker compose run --rm -T lsp python /app/scripts/lsp_probe.py "${1:-todos}"
