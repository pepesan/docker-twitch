#!/bin/bash
# Valida los contratos de producto de datos contra las fuentes reales y publica el catálogo en el bucket plataforma.
# Variable opcional REFERENCIA=AAAA-MM-DD para fijar la fecha de referencia del SLA.
# Requiere las claves de Garage (./03_crear_claves.sh) para publicar en S3.
set -e
cd "$(dirname "$0")"
set -a
[ -f volumes/garage/s3.env ] && . volumes/garage/s3.env
set +a
docker compose -p datahub_catalogo --env-file volumes/datahub.env --profile jobs run --rm --no-deps plataforma \
  python /app/scripts/plataforma_datos.py validar
