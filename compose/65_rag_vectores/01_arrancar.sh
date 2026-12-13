#!/bin/bash
# Arranca Ollama, PostgreSQL con pgvector y Qdrant. No descarga modelos (03_modelos.sh) ni ingesta nada (06_ingesta.sh).
# Requiere ./00_init.sh.
set -e
cd "$(dirname "$0")"
[ -d volumes ] || { echo "Ejecute antes ./00_init.sh" >&2; exit 1; }
docker compose -p rag_vectores up -d --wait ollama pgvector qdrant
echo
echo "Ollama: http://localhost:11435   pgvector: localhost:5439 (rag/rag)   Qdrant: http://localhost:6333/dashboard"
echo "Siguiente paso: ./03_modelos.sh"
