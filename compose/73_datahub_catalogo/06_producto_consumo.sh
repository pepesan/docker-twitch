#!/bin/bash
# Construye el producto de consumo (cruce de tributos y urbanismo), lo muestra y lo publica en el bucket plataforma.
# Requiere las claves de Garage (./03_crear_claves.sh) para publicar en S3.
set -e
cd "$(dirname "$0")"
set -a
[ -f volumes/garage/s3.env ] && . volumes/garage/s3.env
set +a
docker compose -p datahub_catalogo --env-file volumes/datahub.env --profile jobs run --rm --no-deps plataforma \
  python /app/scripts/plataforma_datos.py consumir
