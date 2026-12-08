#!/bin/bash
# Logs de un servicio: ./03_logs.sh datahub-gms (por defecto, GMS)
set -e
cd "$(dirname "$0")"
docker compose -p datahub_catalogo --env-file volumes/datahub.env logs -f --tail=100 "${1:-datahub-gms}"
