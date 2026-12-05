#!/bin/bash
# Preguntas de demostración sobre ambos backends, con sus fuentes
set -e
cd "$(dirname "$0")"
docker compose -p rag_vectores --profile jobs run --rm rag python scripts/rag.py demo
