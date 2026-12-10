#!/bin/bash
# Logs de los servicios (Ctrl+C para salir). Uso: ./14_logs.sh [servicio]
set -e
cd "$(dirname "$0")"
docker compose -p datahub_catalogo --env-file volumes/datahub.env logs -f "$@"
