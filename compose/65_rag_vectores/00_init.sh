#!/bin/bash
# Prepara los directorios del ejemplo. Los modelos están en ../64_ollama_runtime/models (la carpeta
# que monta compose.yaml), así que el modelo descargado en 64 no se repite aquí.
set -e
cd "$(dirname "$0")"

mkdir -p ../64_ollama_runtime/models ./volumes/pgvector ./volumes/qdrant ./volumes/documentos ./volumes/sinteticos
if [ ! -w ../64_ollama_runtime/models ]; then
  echo "ERROR: ../64_ollama_runtime/models no es escribible por este usuario." >&2
  exit 1
fi
# Copia de trabajo de los documentos (el origen versionado está en config/documentos)
if [ -z "$(ls -A ./volumes/documentos 2>/dev/null)" ]; then
  cp config/documentos/*.md ./volumes/documentos/
fi
echo "Modelos en: $(cd ../64_ollama_runtime/models && pwd)"
echo "Siguiente paso: ./01_arrancar.sh"
