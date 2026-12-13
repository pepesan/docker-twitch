#!/bin/bash
# Preguntas de demostración sobre ambos backends, con sus fuentes
# Requiere ./06_ingesta.sh (la ingesta debe estar hecha).
set -e
cd "$(dirname "$0")"
docker compose -p rag_vectores --profile jobs run --rm rag python scripts/rag.py demo
