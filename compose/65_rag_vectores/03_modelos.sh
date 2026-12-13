#!/bin/bash
# Descarga en Ollama los modelos del ejemplo, solo si todavía no están:
#   nomic-embed-text  embeddings: vectoriza los fragmentos
#   gemma4:e4b        generación: respuestas y documentos sintéticos (es GEN_MODEL en compose.yaml)
# Requiere ./01_arrancar.sh. Los modelos se guardan en ../64_ollama_runtime/models, compartidos con 64 y 66.
set -e
cd "$(dirname "$0")"
for MODELO in nomic-embed-text gemma4:e4b; do
  if docker compose -p rag_vectores exec -T ollama ollama list | grep -q "^$MODELO"; then
    echo "==> $MODELO ya está descargado."
  else
    echo "==> Descargando $MODELO..."
    docker compose -p rag_vectores exec -T ollama ollama pull "$MODELO"
  fi
done
