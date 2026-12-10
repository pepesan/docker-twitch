#!/bin/bash
# Construye en local la imagen de la plataforma de datos con el nombre que usa compose.yaml
# (pepesan/data-mesh-plataforma:0.2). Opcional: sin ejecutarlo, Compose descarga la imagen de Docker Hub.
# Para reconstruirla después de cambiar Dockerfile.plataforma: ./00b_construir_imagen.sh
set -e
cd "$(dirname "$0")"

IMAGEN=pepesan/data-mesh-plataforma:0.2
docker build -t "$IMAGEN" -f Dockerfile.plataforma .
echo "Imagen lista: $IMAGEN"
