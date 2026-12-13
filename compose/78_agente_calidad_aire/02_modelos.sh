#!/bin/bash
# Descarga en Ollama los modelos del ejemplo, solo si todavía no están:
#   nomic-embed-text  embeddings de los documentos y de las preguntas
#   gemma4:e4b        modelo del agente (MODELO en compose.yaml)
# Requiere ./01_arrancar.sh.
set -e
cd "$(dirname "$0")"
for MODELO in nomic-embed-text gemma4:e4b; do
  if docker compose exec -T ollama ollama list | grep -q "^$MODELO"; then
    echo "==> $MODELO ya está descargado."
  else
    echo "==> Descargando $MODELO..."
    docker compose exec -T ollama ollama pull "$MODELO"
  fi
done
echo "Siguiente paso: ./03_ingesta.sh"
