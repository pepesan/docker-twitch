#!/bin/bash
# Elimina contenedores y datos (volumes/). Los ficheros los escribe el contenedor como root,
# así que se borran desde la propia imagen de Spark, sin sudo.
set -e
cd "$(dirname "$0")"

docker compose -p lakehouse_iceberg --profile jobs down -v --remove-orphans 2>/dev/null || true

if [ -d ./volumes ]; then
  docker run --rm --user root --entrypoint sh -v "$PWD/volumes:/datos" lakehouse-iceberg-spark:4.1.4 \
    -c 'rm -rf /datos/warehouse /datos/raw'
  rmdir ./volumes 2>/dev/null || true
fi

echo "Lakehouse destruido. Para empezar de cero: ./01_launch.sh"
