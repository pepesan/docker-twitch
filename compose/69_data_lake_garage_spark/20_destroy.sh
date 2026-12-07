#!/bin/bash
# Elimina contenedores y todos los datos del lago (volumes/). La imagen de Spark queda.
set -e
cd "$(dirname "$0")"

docker compose down -v --remove-orphans
if [ -d ./volumes ]; then
  docker run --rm -v "$PWD:/trabajo" -w /trabajo alpine:3.21 rm -rf /trabajo/volumes
fi
echo "Ejemplo 69 destruido. Para empezar de cero: ./01_launch.sh"
