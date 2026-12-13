#!/bin/bash
# Arranca Ollama, el DW de calidad del aire y la base de documentos (pgvector). No descarga modelos ni carga datos.
# Requiere ./00_init.sh.
set -e
cd "$(dirname "$0")"
[ -d volumes ] || { echo "Ejecute antes ./00_init.sh" >&2; exit 1; }
docker compose up -d --wait ollama dw_postgres docs_pgvector
echo
echo "Ollama: http://localhost:11439   DW: localhost:5447 (lectura/lectura)   pgvector: localhost:5448 (rag/rag)"
echo "Siguiente paso: ./02_modelos.sh"
