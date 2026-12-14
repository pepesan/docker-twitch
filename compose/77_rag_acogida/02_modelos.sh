#!/bin/bash
# Descarga los modelos que necesita el ejemplo si no están: embeddings y el modelo base del generador.
set -e
cd "$(dirname "$0")"
BASE=$(jq -r .base scripts/config/modelo.json)
for m in nomic-embed-text "$BASE"; do
  if docker compose exec -T ollama ollama list | awk 'NR>1 {print $1}' | grep -qx "$m"; then
    echo "==> $m ya está descargado"
  else
    docker compose exec -T ollama ollama pull "$m"
  fi
done
echo "Siguiente paso: ./03_crear_modelo.sh"
