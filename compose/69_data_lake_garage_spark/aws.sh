#!/usr/bin/env bash
# Ejecuta la AWS CLI (imagen oficial amazon/aws-cli) dentro de Docker, en la
# misma red que el contenedor garage: el host solo necesita Docker.
# Uso: ./aws.sh s3 ls s3://data-lake/
set -euo pipefail
cd "$(dirname "$0")"

IMAGEN_AWS=amazon/aws-cli:2.43.3
FICHERO=volumes/garage/practica.env

if [ ! -f "$FICHERO" ]; then
  echo "Falta $FICHERO. Ejecuta antes ./06_create_key.sh" >&2
  exit 1
fi
# Lee KEY_ID y SECRET_KEY de la clave 'practica' (fichero local, no versionado)
set -a; . "$FICHERO"; set +a

exec docker run --rm -i \
  --network container:garage \
  -e AWS_ACCESS_KEY_ID="$KEY_ID" \
  -e AWS_SECRET_ACCESS_KEY="$SECRET_KEY" \
  -e AWS_DEFAULT_REGION=garage \
  -e AWS_REQUEST_CHECKSUM_CALCULATION=when_required \
  -e AWS_RESPONSE_CHECKSUM_VALIDATION=when_required \
  -v "$PWD:/work" -w /work \
  "$IMAGEN_AWS" --endpoint-url http://localhost:3900 "$@"
