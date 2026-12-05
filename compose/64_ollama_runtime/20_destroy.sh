#!/bin/bash
# Elimina el contenedor y el enlace ./volumes/ollama. Los modelos de MODELS_ROOT no se borran,
# porque son recursos compartidos y se pueden reutilizar en otros ejemplos.
set -e
cd "$(dirname "$0")"

docker compose -p runtime_ollama down -v --remove-orphans
if [ -L ./volumes/ollama ]; then
  rm ./volumes/ollama
fi
rmdir ./volumes 2>/dev/null || true
echo "Runtime destruido. Los modelos siguen en su ubicación original (no se borran)."
