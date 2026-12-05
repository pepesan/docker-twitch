#!/bin/bash
# Estado de los servicios y modelos instalados
set -e
cd "$(dirname "$0")"
docker compose -p rag_vectores ps
docker compose -p rag_vectores exec -T ollama ollama list
