#!/bin/bash
# Lanza tres peticiones seguidas para ver cómo el runtime atiende varias consultas
set -e
cd "$(dirname "$0")"
source config/modelo.env
for i in 1 2 3; do
  docker run --rm --network runtime_ollama_default -e OLLAMA_URL=http://ollama:11434 -v "$PWD/scripts:/app:ro" python:3.15-alpine python3 /app/demo_runtime.py "$MODELO" "Describe en una frase qué es un data lake (petición $i)." --sin-lista
done
