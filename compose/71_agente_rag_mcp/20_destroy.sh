#!/bin/bash
# Elimina contenedores y los datos de los volúmenes del ejemplo. Conserva la imagen y los modelos de ../64_ollama_runtime/models.
set -e
cd "$(dirname "$0")"
docker compose --profile jobs down -v --remove-orphans
if [ -d ./volumes ]; then
  docker run --rm --user root --entrypoint sh -v "$PWD/volumes:/datos" ollama/ollama:0.40.21 \
    -c 'rm -rf /datos/dw /datos/pgvector' || true
  rmdir ./volumes 2>/dev/null || true
fi
echo "Ejemplo 71 destruido. Los modelos siguen en ../64_ollama_runtime/models."
