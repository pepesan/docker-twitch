#!/bin/bash
# Elimina contenedores, volúmenes de Docker y los datos del DW. Conserva los modelos de MODELS_ROOT.
set -e
cd "$(dirname "$0")"

docker compose -p agente_mcp --profile jobs down -v --remove-orphans 2>/dev/null || true

# El enlace de modelos se quita; los modelos de MODELS_ROOT no se tocan.
if [ -L ./volumes/ollama ]; then rm ./volumes/ollama; fi
if [ -d ./volumes ]; then
  docker run --rm --user root --entrypoint sh -v "$PWD/volumes:/datos" postgres:19.0 \
    -c 'rm -rf /datos/postgres'
  rmdir ./volumes 2>/dev/null || true
fi
echo "Agente destruido. Los modelos siguen en MODELS_ROOT."
