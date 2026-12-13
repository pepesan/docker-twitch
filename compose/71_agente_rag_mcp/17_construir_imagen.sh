#!/bin/bash
# Construye en local la imagen del cliente del agente con el nombre que usa compose.yaml (pepesan/agente-rag-mcp:0.1).
set -e
cd "$(dirname "$0")"
docker compose --profile jobs build agente
echo "Imagen lista: pepesan/agente-rag-mcp:0.1"
