#!/bin/bash
# Prepara el almacenamiento de modelos. Los modelos no van a /home: se guardan en MODELS_ROOT
# (por defecto, la partición externa con más espacio) y ./volumes/ollama apunta allí mediante un enlace.
set -e
cd "$(dirname "$0")"

MODELS_ROOT="${MODELS_ROOT:-/media/pepesan/0c40c1c3-4dfe-4fa9-90e7-da72bcc3b6aa1/pepesan/lab-ia-modelos}"

if [ ! -d "$(dirname "$MODELS_ROOT")" ]; then
  echo "ERROR: la partición de los modelos no está montada: $(dirname "$MODELS_ROOT")" >&2
  echo "Monta el disco o define MODELS_ROOT con otra ruta fuera de /home." >&2
  exit 1
fi

mkdir -p "$MODELS_ROOT/ollama" ./volumes/pgvector ./volumes/qdrant ./volumes/documentos ./volumes/sinteticos
if [ -e ./volumes/ollama ] && [ ! -L ./volumes/ollama ]; then
  echo "ERROR: ./volumes/ollama existe y no es un enlace. Muévelo o bórralo." >&2
  exit 1
fi
ln -sfn "$MODELS_ROOT/ollama" ./volumes/ollama
echo "Modelos en: $MODELS_ROOT/ollama (enlazado desde ./volumes/ollama)"
# Copia de trabajo de los documentos (el origen versionado está en config/documentos)
if [ -z "$(ls -A ./volumes/documentos 2>/dev/null)" ]; then
  cp config/documentos/*.md ./volumes/documentos/
fi
echo "Siguiente paso: ./01_launch.sh"
