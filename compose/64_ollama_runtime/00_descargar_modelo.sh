#!/bin/bash
# Descarga el modelo ANTES de arrancar Open WebUI, usando el servidor Ollama de Docker Compose.
# 1. Arranca solo el contenedor ollama (runtime_ollama).
# 2. Comprueba con ollama list si el modelo ya está en ./models: si está, no lo descarga.
# 3. Si no está, lo descarga con ollama pull dentro de ese contenedor.
# Uso: ./00_descargar_modelo.sh [modelo]   (por defecto, MODELO de config/modelo.env)
set -e
cd "$(dirname "$0")"

source config/modelo.env
MODELO_A_DESCARGAR=${1:-$MODELO}

./00_init.sh >/dev/null

echo "==> Arrancando solo el servidor Ollama con Docker Compose"
docker compose -p runtime_ollama up -d --wait ollama

if docker compose -p runtime_ollama exec -T ollama ollama list \
    | awk 'NR>1 {print $1}' | grep -qx "$MODELO_A_DESCARGAR"; then
  echo "==> $MODELO_A_DESCARGAR ya está descargado en ./models; no se vuelve a descargar"
else
  echo "==> Descargando $MODELO_A_DESCARGAR en ./models (la primera vez tarda)"
  docker compose -p runtime_ollama exec -T ollama ollama pull "$MODELO_A_DESCARGAR"
fi

docker compose -p runtime_ollama exec -T ollama ollama list
echo "Modelo listo: $MODELO_A_DESCARGAR"
