#!/bin/bash
# Estado del runtime y modelos instalados
set -e
cd "$(dirname "$0")"
docker compose ps
docker compose exec -T ollama ollama list
