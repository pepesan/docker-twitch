#!/bin/bash
# Descarga otro modelo al almacenamiento de modelos. Uso: ./04_descargar_modelo.sh qwen2.5:0.5b
set -e
cd "$(dirname "$0")"
[ -n "$1" ] || { echo "Uso: $0 <modelo:etiqueta>"; exit 1; }
docker compose -p runtime_ollama exec -T ollama ollama pull "$1"
