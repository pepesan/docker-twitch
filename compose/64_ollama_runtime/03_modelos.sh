#!/bin/bash
# Descarga el modelo de config/modelo.env y el embedding nomic-embed-text en ./models, solo si faltan.
# 1. Arranca solo el contenedor ollama (runtime_ollama), si no está ya en marcha.
# 2. Comprueba con ollama list si el modelo ya está en ./models: si está, no lo descarga.
# 3. Si no está, lo descarga con ollama pull dentro de ese contenedor.
# Uso: ./03_modelos.sh [modelo]   (por defecto, MODELO de config/modelo.env)
set -e
cd "$(dirname "$0")"

source config/modelo.env
MODELO_A_DESCARGAR=${1:-$MODELO}

./00_init.sh >/dev/null

echo "==> Arrancando solo el servidor Ollama con Docker Compose"
docker compose up -d --wait ollama

if docker compose exec -T ollama ollama list \
    | awk 'NR>1 {print $1}' | grep -qx "$MODELO_A_DESCARGAR"; then
  echo "==> $MODELO_A_DESCARGAR ya está descargado en ./models; no se vuelve a descargar"
else
  echo "==> Descargando $MODELO_A_DESCARGAR en ./models (la primera vez tarda)"
  docker compose exec -T ollama ollama pull "$MODELO_A_DESCARGAR"
fi

docker compose exec -T ollama ollama list
# Embedding para el RAG de Open WebUI (RAG_EMBEDDING_MODEL en compose.yaml): solo si falta.
if docker compose exec -T ollama ollama list | awk 'NR>1 {print $1}' | grep -q '^nomic-embed-text'; then
  echo "==> nomic-embed-text ya está descargado; no se vuelve a descargar"
else
  docker compose exec -T ollama ollama pull nomic-embed-text
fi

echo "Modelo listo: $MODELO_A_DESCARGAR"
