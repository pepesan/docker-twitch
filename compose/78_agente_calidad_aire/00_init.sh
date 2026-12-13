#!/bin/bash
# Prepara el ejemplo 78: directorios, carpeta de modelos, imagen del cliente y el libro oficial de Eustat.
# El libro (ICA 2024, CC BY 4.0) se descarga de euskadi.eus en volumes/fuentes/ y no se versiona.
# Es idempotente: si el libro ya está y su suma coincide, no hace nada.
set -e
cd "$(dirname "$0")"
IMAGEN=pepesan/agente-rag-mcp:0.1
URL=https://www.euskadi.eus/contenidos/estadistica/amb_ica_2024/opendata/ICA_2024_es.xlsx
LIBRO=./volumes/fuentes/ICA_2024_es.xlsx
SUMA=8b0f4843b7594a8102157ca1c0421bc810a9d7aa5f4609b6b56b8df7e27da3f5

command -v docker >/dev/null || { echo "Falta docker" >&2; exit 1; }
docker compose version >/dev/null

mkdir -p ../64_ollama_runtime/models ./volumes/dw ./volumes/pgvector ./volumes/fuentes
if [ ! -w ../64_ollama_runtime/models ]; then
  echo "ERROR: ../64_ollama_runtime/models no es escribible por este usuario." >&2
  exit 1
fi

if [ ! -f "$LIBRO" ] || ! echo "$SUMA  $LIBRO" | sha256sum -c --status; then
  echo "==> Descargando el libro ICA 2024 de euskadi.eus..."
  curl -fL --retry 3 -o "$LIBRO.parcial" "$URL"
  mv "$LIBRO.parcial" "$LIBRO"
  echo "$SUMA  $LIBRO" | sha256sum -c --status || { echo "ERROR: la suma del libro no coincide." >&2; exit 1; }
fi

if ! docker image inspect "$IMAGEN" >/dev/null 2>&1; then
  echo "==> Descargando $IMAGEN de Docker Hub..."
  docker pull "$IMAGEN"
fi
echo "Siguiente paso: ./01_arrancar.sh"
