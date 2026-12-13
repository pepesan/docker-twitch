#!/bin/bash
# Construye en local las dos imágenes del ejemplo: el agente (cliente y servidor MCP) y la pasarela mcpo.
# Con --subir las publica en Docker Hub (requiere "docker login"). Sin construirlas, Compose las descarga.
set -e
cd "$(dirname "$0")"

docker build -t pepesan/agente-mcp-dw:0.1 -f Dockerfile.agente .
docker build -t pepesan/mcpo-dw:0.1 -f Dockerfile.mcpo .
echo "Imágenes listas: pepesan/agente-mcp-dw:0.1 y pepesan/mcpo-dw:0.1"

if [ "${1:-}" = "--subir" ]; then
  docker push pepesan/agente-mcp-dw:0.1
  docker push pepesan/mcpo-dw:0.1
fi
