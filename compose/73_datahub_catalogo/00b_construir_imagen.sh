#!/bin/bash
# Construye en local la imagen de la ingesta de DataHub con el nombre que usa compose.yaml
# (pepesan/datahub-ingesta:1.9.0.4). Opcional: sin ejecutarlo, Compose descarga la imagen de Docker Hub.
# Para reconstruirla después de cambiar Dockerfile.ingesta: ./00b_construir_imagen.sh
set -e
cd "$(dirname "$0")"

IMAGEN=pepesan/datahub-ingesta:1.9.0.4
docker build -t "$IMAGEN" -f Dockerfile.ingesta .
echo "Imagen lista: $IMAGEN"
