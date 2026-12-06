#!/bin/bash
# Genera los documentos sintéticos con el modelo local y, después, trocea los reales y los sintéticos,
# calcula embeddings y los carga en pgvector y en Qdrant (recarga completa)
set -e
cd "$(dirname "$0")"
docker compose -p rag_vectores --profile jobs run --rm --build rag python scripts/generar_sinteticos.py
docker compose -p rag_vectores --profile jobs run --rm rag python scripts/rag.py ingesta ambos
