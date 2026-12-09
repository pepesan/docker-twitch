#!/bin/bash
# Elimina contenedores, bases vectoriales y la copia de documentos y los sintéticos generados. Conserva los modelos de ../64_ollama_runtime/models.
set -e
cd "$(dirname "$0")"

docker compose -p rag_vectores --profile jobs down -v --remove-orphans
if [ -d ./volumes ]; then
  docker run --rm --user root --entrypoint sh -v "$PWD/volumes:/datos" ollama/ollama:0.40.21 \
    -c 'rm -rf /datos/pgvector /datos/qdrant /datos/documentos /datos/sinteticos' || true
  rmdir ./volumes 2>/dev/null || true
fi
echo "RAG destruido. Los modelos siguen en ../64_ollama_runtime/models."
