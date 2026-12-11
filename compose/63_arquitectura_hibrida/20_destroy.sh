#!/bin/bash
# Elimina contenedores, volúmenes de Docker y ./volumes (datos del lago, Kafka y DW).
set -e
cd "$(dirname "$0")"

docker compose -p hibrida_63 --profile jobs down -v --remove-orphans 2>/dev/null || true

if [ -d ./volumes ]; then
  # Los ficheros los escriben contenedores como root: se borran desde la imagen de Spark.
  docker run --rm --user root --entrypoint sh -v "$PWD/volumes:/datos" pepesan/hibrida-spark:4.1.4 \
    -c 'rm -rf /datos/garage /datos/garage-ui /datos/landing /datos/postgres /datos/kafka'
  rmdir ./volumes 2>/dev/null || true
fi

echo "Arquitectura híbrida destruida."
