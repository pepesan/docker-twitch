#!/bin/bash
# Elimina el contenedor. Los modelos de ./models se conservan para no volver a descargarlos.
set -e
cd "$(dirname "$0")"
docker compose down -v --remove-orphans
echo "Runtime destruido. Los modelos de ./models se conservan (para borrarlos: rm -rf ./models)."
