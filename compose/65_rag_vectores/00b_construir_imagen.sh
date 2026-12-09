#!/bin/bash
# Construye en local la imagen del cliente RAG con el nombre que usa compose.yaml
# (pepesan/rag-vectores:0.1). Opcional: sin ejecutarlo, Compose descarga la imagen de Docker Hub.
# Para reconstruirla después de cambiar Dockerfile.rag: ./00b_construir_imagen.sh
set -e
cd "$(dirname "$0")"

IMAGEN=pepesan/rag-vectores:0.1
docker build -t "$IMAGEN" -f Dockerfile.rag .
echo "Imagen lista: $IMAGEN"
