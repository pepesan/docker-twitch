#!/bin/bash
# Logs de los servicios (Ctrl+C para salir). Uso: ./10_logs.sh [servicio]
set -e
cd "$(dirname "$0")"
docker compose logs -f "$@"
