#!/bin/bash
# Demostración del runtime: lista modelos, genera texto y mide el tiempo de respuesta
set -e
cd "$(dirname "$0")"
source config/modelo.env
docker run --rm --network runtime_ollama_default -e OLLAMA_URL=http://ollama:11434 -v "$PWD/scripts:/app:ro" python:3.15-alpine python3 /app/demo_runtime.py "$MODELO"
