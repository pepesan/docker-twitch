#!/bin/bash
# Prepara los directorios del ejemplo. Los modelos están en ../64_ollama_runtime/models (la carpeta
# que monta compose.yaml), así que el modelo descargado en 64 no se repite aquí.
# ./volumes lo crea Compose al montar el volumen de PostgreSQL (como root del contenedor).
set -e
cd "$(dirname "$0")"

mkdir -p ../64_ollama_runtime/models
if [ ! -w ../64_ollama_runtime/models ]; then
  echo "ERROR: ../64_ollama_runtime/models no es escribible por este usuario." >&2
  exit 1
fi
echo "Modelos en: $(cd ../64_ollama_runtime/models && pwd)"
