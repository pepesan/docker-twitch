#!/bin/bash
# Elimina los contenedores y el volumen de Open WebUI. Los modelos de ./models se conservan,
# para no volver a descargarlos en el siguiente arranque.
set -e
cd "$(dirname "$0")"

docker compose -p runtime_ollama down -v --remove-orphans
echo "Runtime destruido. Los modelos de ./models se conservan (para borrarlos: rm -rf ./models)."
