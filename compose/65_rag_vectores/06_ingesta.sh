#!/bin/bash
# Trocea los documentos reales y los sintéticos, calcula los embeddings y los carga en pgvector y/o Qdrant
# (recarga completa). Uso: ./06_ingesta.sh [pgvector|qdrant|ambos]   (por defecto, ambos)
# Requiere ./03_modelos.sh. Los sintéticos se generan antes con ./05_generar_sinteticos.sh.
set -e
cd "$(dirname "$0")"
docker compose -p rag_vectores --profile jobs run --rm rag python scripts/rag.py ingesta "${1:-ambos}"
