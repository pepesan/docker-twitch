#!/usr/bin/env bash
# Ejecuta la AWS CLI (imagen oficial amazon/aws-cli) dentro de Docker, en la
# misma red que el contenedor garage: el host solo necesita Docker.
# Usa la clave 'lector' (solo lectura): sirve para inspeccionar el bucket, no para modificarlo.
# Uso: ./aws.sh s3 ls s3://lakehouse/warehouse/ --recursive
set -euo pipefail
cd "$(dirname "$0")"

IMAGEN_AWS=amazon/aws-cli:2.43.3
FICHERO=volumes/garage/lector.env

if [ ! -f "$FICHERO" ]; then
  echo "Falta $FICHERO. Ejecuta antes ./08_crear_lago.sh" >&2
  exit 1
fi
# Lee AWS_ACCESS_KEY_ID y AWS_SECRET_ACCESS_KEY de la clave 'lector' (fichero local, no versionado)
set -a; . "$FICHERO"; set +a

exec docker run --rm -i \
  --network container:lakehouse_iceberg_garage \
  -e AWS_ACCESS_KEY_ID="$AWS_ACCESS_KEY_ID" \
  -e AWS_SECRET_ACCESS_KEY="$AWS_SECRET_ACCESS_KEY" \
  -e AWS_DEFAULT_REGION=garage \
  -e AWS_REQUEST_CHECKSUM_CALCULATION=when_required \
  -e AWS_RESPONSE_CHECKSUM_VALIDATION=when_required \
  -v "$PWD:/work" -w /work \
  "$IMAGEN_AWS" --endpoint-url http://localhost:3900 "$@"
