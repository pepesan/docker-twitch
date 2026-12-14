#!/bin/bash
# Arranca el runtime de Ollama. No descarga modelos (02_modelos.sh). Requiere ./00_init.sh.
set -e
cd "$(dirname "$0")"
[ -d models ] || { echo "Ejecute antes ./00_init.sh" >&2; exit 1; }

docker compose up -d --wait ollama
echo "API de Ollama: http://localhost:11438"
echo "Siguiente paso: ./02_modelos.sh"
