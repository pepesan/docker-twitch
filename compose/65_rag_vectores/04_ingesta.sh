#!/bin/bash
# Trocea los documentos, calcula embeddings y los carga en pgvector y en Qdrant (recarga completa)
set -e
cd "$(dirname "$0")"
docker compose -p rag_vectores --profile jobs run --rm --build rag python scripts/rag.py ingesta ambos
