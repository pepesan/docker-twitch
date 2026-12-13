#!/bin/bash
# Prepara el ejemplo 76 para omp en contenedores. Idempotente:
#  - comprueba Docker y descarga la imagen pepesan/lsp-servidores:0.2 si no existe en local;
#  - crea ./workspace (copia editable de proyectos/) si no existe; no lo sobrescribe;
#  - arranca ollama y descarga gemma4:e4b solo si todavía no está.
# Uso: ./00_init.sh
set -e
cd "$(dirname "$0")"
MODELO=gemma4:e4b
IMAGEN=pepesan/lsp-servidores:0.2

command -v docker >/dev/null || { echo "Falta docker" >&2; exit 1; }
docker compose version >/dev/null

if ! docker image inspect "$IMAGEN" >/dev/null 2>&1; then
  echo "Descargando $IMAGEN de Docker Hub..."
  docker pull "$IMAGEN"
fi

if [ ! -d workspace ]; then
  cp -a proyectos workspace
  echo "workspace/ creado desde proyectos/ (copia editable)."
fi

docker compose --profile omp up -d --wait ollama
if docker compose --profile omp exec -T ollama ollama list | grep -q "^$MODELO"; then
  echo "==> $MODELO ya está descargado."
else
  echo "==> Descargando $MODELO..."
  docker compose --profile omp exec -T ollama ollama pull "$MODELO"
fi
echo "Listo. Arranque omp con: ./21_omp.sh python|ts|java"
