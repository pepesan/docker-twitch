#!/bin/bash
# Arranca Ollama, el DW de ventas y la base de documentos (pgvector). No descarga modelos ni ingesta documentos.
# Requiere ./00_init.sh.
set -e
cd "$(dirname "$0")"
[ -d volumes ] || { echo "Ejecute antes ./00_init.sh" >&2; exit 1; }
docker compose up -d --wait ollama dw_postgres docs_pgvector
echo
echo "Ollama: http://localhost:11437   DW: localhost:5445 (lectura/lectura)   pgvector: localhost:5446 (rag/rag)"
echo "Siguiente paso: ./02_modelos.sh"
