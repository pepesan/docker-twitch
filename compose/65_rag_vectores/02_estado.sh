#!/bin/bash
# Estado de los servicios y modelos instalados
# Requiere ./01_arrancar.sh y ./03_modelos.sh.
set -e
cd "$(dirname "$0")"
docker compose -p rag_vectores ps
docker compose -p rag_vectores exec -T ollama ollama list
