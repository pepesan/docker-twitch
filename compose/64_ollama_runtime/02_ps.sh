#!/bin/bash
# Estado del runtime y modelos instalados
set -e
cd "$(dirname "$0")"
docker compose -p runtime_ollama ps
docker compose -p runtime_ollama exec -T ollama ollama list
