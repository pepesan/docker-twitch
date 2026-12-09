#!/bin/bash
# Elimina contenedores, volúmenes de Docker y los datos del DW. Conserva los modelos de ../64_ollama_runtime/models.
# ./volumes es propiedad de root (lo crea el contenedor de PostgreSQL), así que se borra con un contenedor.
set -e
cd "$(dirname "$0")"

docker compose -p agente_mcp --profile jobs down -v --remove-orphans 2>/dev/null || true

if [ -e ./volumes ]; then
  docker run --rm --user root --entrypoint sh -v "$PWD:/trabajo" postgres:19.0 -c 'rm -rf /trabajo/volumes'
fi
echo "Agente destruido. Los modelos siguen en ../64_ollama_runtime/models."
