#!/bin/bash
# Prepara la configuración local de OpenClaw. Es idempotente:
# si .env o volumes/openclaw/openclaw.json ya existen, no los toca.
set -e
cd "$(dirname "$0")"

# Token del gateway y versión de la imagen: se generan una vez en .env (no versionado)
if [ ! -f .env ]; then
  umask 077
  {
    echo "OPENCLAW_IMAGE=ghcr.io/openclaw/openclaw:2026.12.3"
    echo "OPENCLAW_GATEWAY_PORT=18789"
    echo "OPENCLAW_GATEWAY_TOKEN=$(openssl rand -hex 32)"
  } > .env
  echo "Creado .env con un token de gateway aleatorio"
fi

mkdir -p volumes/openclaw/workspace
if [ ! -f volumes/openclaw/openclaw.json ]; then
  cp config/openclaw.json.tpl volumes/openclaw/openclaw.json
  echo "Creado volumes/openclaw/openclaw.json desde la plantilla"
fi
echo "Configuración lista en ./volumes/openclaw"
