#!/bin/bash
set -e
cd "$(dirname "$0")"

./00_init.sh
docker compose pull
docker compose up -d --wait

PUERTO=${OPENCLAW_GATEWAY_PORT:-$(grep '^OPENCLAW_GATEWAY_PORT=' .env | cut -d= -f2)}
echo
echo "OpenClaw listo: http://127.0.0.1:${PUERTO}/"
echo "Token: está en .env (variable OPENCLAW_GATEWAY_TOKEN). Pégalo en Settings de la interfaz."
