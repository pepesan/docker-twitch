#!/bin/bash
# Descarga un modelo al runtime del ejemplo. Uso: ./04_descargar_modelo.sh gemma4:e4b
# Si ya está descargado, no lo descarga de nuevo. Requiere ./01_arrancar.sh.
set -e
cd "$(dirname "$0")"
[ -n "$1" ] || { echo "Uso: $0 <modelo:etiqueta>"; exit 1; }

if docker compose exec -T ollama ollama list | awk 'NR>1 {print $1}' | grep -qx "$1"; then
  echo "==> $1 ya está descargado; no se vuelve a descargar"
else
  docker compose exec -T ollama ollama pull "$1"
fi
