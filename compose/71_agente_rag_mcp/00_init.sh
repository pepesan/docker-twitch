#!/bin/bash
# Prepara el ejemplo 71: directorios de datos, carpeta de modelos e imagen del cliente. Es idempotente.
# La imagen del cliente se descarga de Docker Hub (pepesan/agente-rag-mcp:0.1). Construirla en local
# es opcional: ver ./17_construir_imagen.sh.
# Los modelos están en ../64_ollama_runtime/models (la carpeta que monta compose.yaml).
set -e
cd "$(dirname "$0")"
IMAGEN=pepesan/agente-rag-mcp:0.1

command -v docker >/dev/null || { echo "Falta docker" >&2; exit 1; }
docker compose version >/dev/null

mkdir -p ../64_ollama_runtime/models ./volumes/dw ./volumes/pgvector
if [ ! -w ../64_ollama_runtime/models ]; then
  echo "ERROR: ../64_ollama_runtime/models no es escribible por este usuario." >&2
  exit 1
fi
if ! docker image inspect "$IMAGEN" >/dev/null 2>&1; then
  echo "==> Descargando $IMAGEN de Docker Hub..."
  docker pull "$IMAGEN"
fi
echo "Siguiente paso: ./01_arrancar.sh"
