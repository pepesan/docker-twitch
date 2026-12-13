#!/bin/bash
# Descarga modelos en Ollama. Uso:
#   ./02_descargar_modelo.sh                    descarga el modelo de config/modelo.env (el que usa el ejemplo)
#   ./02_descargar_modelo.sh gemma4:e4b         descarga solo los modelos indicados
#   ./02_descargar_modelo.sh llama3.2:3b gemma4:e4b
# Los modelos que ya están descargados se saltan. La primera descarga de cada uno tarda.
# Requiere ./01_lanzar.sh (Ollama en marcha).
set -e
cd "$(dirname "$0")"
source config/modelo.env

MODELOS=("$@")
[ ${#MODELOS[@]} -gt 0 ] || MODELOS=("$MODELO")

EN_OLLAMA=$(docker compose exec -T ollama ollama list | awk 'NR>1 {print $1}')
for m in "${MODELOS[@]}"; do
  if grep -qx "$m" <<< "$EN_OLLAMA"; then
    echo "==> $m ya está descargado; no se vuelve a descargar"
  else
    echo "==> Descargando $m (la primera vez tarda)"
    docker compose exec -T ollama ollama pull "$m"
  fi
done
