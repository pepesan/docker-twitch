#!/bin/bash
# Elimina contenedores y los datos de los volúmenes del ejemplo. Conserva la imagen, los modelos de
# ../64_ollama_runtime/models y el libro descargado en volumes/fuentes/.
set -e
cd "$(dirname "$0")"
docker compose --profile jobs down -v --remove-orphans
if [ -d ./volumes/dw ] || [ -d ./volumes/pgvector ]; then
  docker run --rm --user root --entrypoint sh -v "$PWD/volumes:/datos" ollama/ollama:0.40.21 \
    -c 'rm -rf /datos/dw /datos/pgvector' || true
fi
echo "Ejemplo 78 destruido. Los modelos siguen en ../64_ollama_runtime/models y el libro en volumes/fuentes/."
