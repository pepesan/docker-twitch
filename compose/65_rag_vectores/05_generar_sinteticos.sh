#!/bin/bash
# Genera con el modelo de generación (gemma4:e4b) los documentos sintéticos del corpus, en volumes/sinteticos.
# En CPU tarda varios minutos. Requiere ./03_modelos.sh. Después, ./06_ingesta.sh los carga en pgvector y Qdrant.
set -e
cd "$(dirname "$0")"
docker compose -p rag_vectores --profile jobs run --rm rag python scripts/generar_sinteticos.py
