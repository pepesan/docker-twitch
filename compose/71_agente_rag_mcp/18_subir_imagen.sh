#!/bin/bash
# Sube a Docker Hub la imagen local pepesan/agente-rag-mcp:0.1 (la que usa compose.yaml).
# Requiere ./17_construir_imagen.sh y "docker login" con la cuenta pepesan.
set -e
cd "$(dirname "$0")"
IMAGEN=pepesan/agente-rag-mcp:0.1
docker image inspect "$IMAGEN" >/dev/null 2>&1 || { echo "No existe $IMAGEN en local. Ejecuta antes ./17_construir_imagen.sh" >&2; exit 1; }
docker push "$IMAGEN"
