#!/bin/bash
# Muestra los logs de los servicios del entorno (Ctrl+C para salir).
# Uso: ./03_logs.sh [servicio]   ej.: ./03_logs.sh dw_postgres
set -e
cd "$(dirname "$0")"
docker compose -p data_warehouse logs -f "$@"
