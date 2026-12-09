#!/bin/bash
# Construye en local la imagen del agente y servidor MCP con el nombre que usa compose.yaml
# (pepesan/agente-mcp-dw:0.1). Opcional: sin ejecutarlo, Compose descarga la imagen de Docker Hub.
# Para reconstruirla después de cambiar el Dockerfile: ./00b_construir_imagen.sh
set -e
cd "$(dirname "$0")"

IMAGEN=pepesan/agente-mcp-dw:0.1
docker build -t "$IMAGEN" -f Dockerfile.agente .
echo "Imagen lista: $IMAGEN"
