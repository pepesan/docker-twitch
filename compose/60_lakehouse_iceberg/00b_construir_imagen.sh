#!/bin/bash
# Construye en local la imagen Spark + Iceberg con el nombre que usa compose.yaml
# (pepesan/lakehouse-iceberg-spark:4.1.4). Opcional: sin ejecutarlo, Compose descarga la imagen de Docker Hub.
# Para reconstruirla después de cambiar el Dockerfile: ./00b_construir_imagen.sh
set -e
cd "$(dirname "$0")"

IMAGEN=pepesan/lakehouse-iceberg-spark:4.1.4
docker build -t "$IMAGEN" .
echo "Imagen lista: $IMAGEN"
