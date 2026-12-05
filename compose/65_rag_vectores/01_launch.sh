#!/bin/bash
# Arranca Ollama, pgvector y Qdrant, descarga el modelo de embeddings, ingesta los documentos
# en ambos backends y ejecuta la demostración de preguntas.
set -e
cd "$(dirname "$0")"

./00_init.sh

docker compose -p rag_vectores up -d --wait ollama pgvector qdrant

echo "==> Descargando el modelo de embeddings (nomic-embed-text)"
docker compose -p rag_vectores exec -T ollama ollama pull nomic-embed-text

./04_ingesta.sh
./05_consultas.sh

echo
echo "Ollama: http://localhost:11435   pgvector: localhost:5439 (rag/rag)   Qdrant: http://localhost:6333/dashboard"
