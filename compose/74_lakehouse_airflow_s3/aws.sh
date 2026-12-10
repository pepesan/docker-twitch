#!/bin/bash
# Ejecuta la AWS CLI (imagen oficial amazon/aws-cli) dentro de Docker, en la misma red que el contenedor garage:
# el host solo necesita Docker. Uso: ./aws.sh s3 ls s3://lakehouse/
set -euo pipefail
cd "$(dirname "$0")"

IMAGEN_AWS=amazon/aws-cli:2.43.3
FICHERO=volumes/garage/s3.env

if [ ! -f "$FICHERO" ]; then
  echo "Falta $FICHERO. Ejecuta antes ./04_crear_claves.sh" >&2
  exit 1
fi
set -a; . "$FICHERO"; set +a

exec docker run --rm -i \
  --network container:lakehouse_airflow_garage \
  -e AWS_ACCESS_KEY_ID="$KEY_ID" \
  -e AWS_SECRET_ACCESS_KEY="$SECRET_KEY" \
  -e AWS_DEFAULT_REGION=garage \
  -e AWS_REQUEST_CHECKSUM_CALCULATION=when_required \
  -e AWS_RESPONSE_CHECKSUM_VALIDATION=when_required \
  -v "$PWD:/work" -w /work \
  "$IMAGEN_AWS" --endpoint-url http://localhost:3900 "$@"
