#!/bin/bash
# Logs de los servicios (Ctrl+C para salir). Uso: ./03_logs.sh [servicio]
set -e
cd "$(dirname "$0")"
docker compose -p rag_vectores logs -f "$@"
