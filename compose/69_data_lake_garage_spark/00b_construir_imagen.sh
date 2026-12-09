#!/bin/bash
# Construye en local la imagen de Spark con el mismo nombre que usa compose.yaml
# (pepesan/lago_spark:4.1.4). Opcional: sin ejecutarlo, ./01_launch.sh descarga la imagen publicada en Docker Hub.
# Si la imagen ya existe en local, Compose la usa sin descargarla. Para reconstruirla: ./00b_construir_imagen.sh
set -e
cd "$(dirname "$0")"

IMAGEN=pepesan/lago_spark:4.1.4
docker build -t "$IMAGEN" .

# Comprobación: los dos jars extra tienen los SHA-1 que fija el Dockerfile
docker run --rm --entrypoint sh "$IMAGEN" -c 'sha1sum /opt/spark/jars/hadoop-aws-3.4.2.jar /opt/spark/jars/bundle-2.29.52.jar'
echo "Imagen lista: $IMAGEN"
