#!/bin/bash
# Arranca Ollama y Open WebUI. No descarga modelos (03_modelos.sh) ni hace consultas (05_consultas.sh).
# Requiere ./00_init.sh.
set -e
cd "$(dirname "$0")"
[ -d models ] || { echo "Ejecute antes ./00_init.sh" >&2; exit 1; }

docker compose up -d --wait ollama open-webui

echo
echo "API de Ollama: http://localhost:11434"
echo "Open WebUI:    http://localhost:3010 (admin@example.com / admin-laboratorio)"
echo "Siguiente paso: ./03_modelos.sh"
