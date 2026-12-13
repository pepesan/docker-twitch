#!/bin/bash
# Logs de los servicios (Ctrl+C para salir). Uso: ./10_logs.sh [servicio]
# Requiere ./01_arrancar.sh.
set -e
cd "$(dirname "$0")"
docker compose -p rag_vectores logs -f "$@"
