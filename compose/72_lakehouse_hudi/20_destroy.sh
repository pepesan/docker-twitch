#!/bin/bash
# Elimina contenedores y datos (volumes/: Garage con el lakehouse y los ficheros de origen).
# Los ficheros los escriben contenedores como root, así que se borran desde la propia imagen de Spark, sin sudo.
set -e
cd "$(dirname "$0")"

docker compose -p lakehouse_hudi --profile jobs down -v --remove-orphans 2>/dev/null || true

if [ -d ./volumes ]; then
  docker run --rm --user root --entrypoint sh -v "$PWD/volumes:/datos" pepesan/lakehouse-hudi-spark:4.1.4 \
    -c 'rm -rf /datos/garage /datos/garage-ui /datos/raw'
  rmdir ./volumes 2>/dev/null || true
fi

echo "Lakehouse destruido. Para empezar de cero: ./01_arrancar_garage.sh, ./02_crear_lago.sh y ./03_arrancar_spark.sh"
