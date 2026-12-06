#!/bin/bash
# Prepara el almacenamiento de modelos y de datos. Los modelos no van a /home: se guardan en MODELS_ROOT
# (la partición externa con más espacio) y ./volumes/ollama apunta allí mediante un enlace.
# Comparte la carpeta de modelos con el ejemplo 64: el modelo ya descargado no se repite.
set -e
cd "$(dirname "$0")"

MODELS_ROOT="${MODELS_ROOT:-/media/pepesan/0c40c1c3-4dfe-4fa9-90e7-da72bcc3b6aa1/pepesan/lab-ia-modelos}"

if [ ! -d "$(dirname "$MODELS_ROOT")" ]; then
  echo "ERROR: la partición de los modelos no está montada: $(dirname "$MODELS_ROOT")" >&2
  echo "Monta el disco o define MODELS_ROOT con otra ruta fuera de /home." >&2
  exit 1
fi

mkdir -p "$MODELS_ROOT/ollama" ./volumes/postgres
if [ -e ./volumes/ollama ] && [ ! -L ./volumes/ollama ]; then
  echo "ERROR: ./volumes/ollama existe y no es un enlace. Muévelo o bórralo." >&2
  exit 1
fi
ln -sfn "$MODELS_ROOT/ollama" ./volumes/ollama
echo "Modelos en: $MODELS_ROOT/ollama (enlazado desde ./volumes/ollama)"
