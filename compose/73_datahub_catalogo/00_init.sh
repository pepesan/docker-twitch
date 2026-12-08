#!/bin/bash
# Prepara volumes/ y genera los secretos de DataHub (volumes/datahub.env). Es idempotente:
# si el fichero ya existe, no se regenera (cambiarlo invalidaría los tokens ya emitidos).
set -e
cd "$(dirname "$0")"

mkdir -p ./volumes/tributos

if [ ! -f ./volumes/datahub.env ]; then
  {
    echo "DATAHUB_VERSION=v1.9.1"
    echo "DATAHUB_TOKEN_SERVICE_SALT=$(openssl rand -hex 16)"
    echo "DATAHUB_TOKEN_SERVICE_SIGNING_KEY=$(openssl rand -base64 32)"
    echo "DATAHUB_SYSTEM_CLIENT_SECRET=$(openssl rand -hex 16)"
    echo "DATAHUB_SECRET=$(openssl rand -hex 32)"
    echo "UI_INGESTION_DEFAULT_CLI_VERSION=1.9.0.4"
  } > ./volumes/datahub.env
  chmod 600 ./volumes/datahub.env
  echo "Secretos generados en ./volumes/datahub.env (no van al repo)."
else
  echo "Secretos ya existentes en ./volumes/datahub.env: no se regeneran."
fi
echo "Listo. Siguiente paso: ./01_launch.sh"
