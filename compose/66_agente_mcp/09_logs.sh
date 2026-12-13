#!/bin/bash
# Uso: ./09_logs.sh [servicio]. Sin argumento muestra todos los servicios.
cd "$(dirname "$0")"
docker compose logs -f --tail=100 "$@"
