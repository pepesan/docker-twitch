#!/bin/bash
# Logs de los dominios (Ctrl+C para salir). Uso: ./09_logs.sh [servicio]
set -e
cd "$(dirname "$0")"
docker compose -p data_mesh logs -f "$@"
