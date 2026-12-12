#!/bin/bash
# Uso: ./13_logs.sh [servicio]. Sin argumento muestra todos los servicios.
cd "$(dirname "$0")"
docker compose -p hibrida_63 logs -f --tail=100 "$@"
