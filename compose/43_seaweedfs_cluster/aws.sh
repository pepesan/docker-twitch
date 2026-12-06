#!/usr/bin/env bash
# Ejecuta la AWS CLI (imagen oficial amazon/aws-cli) dentro de Docker, en la red
# del HAProxy del cluster. Las credenciales S3 se leen de s3-config/s3.json
# (generado por 00_init.sh) y no se muestran.
# Uso: ./aws.sh s3 ls
set -euo pipefail
cd "$(dirname "$0")"

IMAGEN_AWS=amazon/aws-cli:2.43.3

if [ ! -f s3-config/s3.json ]; then
  echo "Falta s3-config/s3.json. Ejecuta antes ./00_init.sh" >&2
  exit 1
fi

# Python viene dentro de la imagen de AWS CLI: no hace falta nada en el host
read -r ACCESS_KEY SECRET_KEY < <(docker run --rm --entrypoint python3 \
  -v "$PWD/s3-config:/cfg:ro" "$IMAGEN_AWS" -c \
  "import json;c=json.load(open('/cfg/s3.json'))['identities'][0]['credentials'][0];print(c['accessKey'], c['secretKey'])")

exec docker run --rm -i \
  --network container:seaweedfs-haproxy \
  -e AWS_ACCESS_KEY_ID="$ACCESS_KEY" \
  -e AWS_SECRET_ACCESS_KEY="$SECRET_KEY" \
  -e AWS_DEFAULT_REGION=us-east-1 \
  -e AWS_REQUEST_CHECKSUM_CALCULATION=when_required \
  -e AWS_RESPONSE_CHECKSUM_VALIDATION=when_required \
  -v "$PWD:/work" -w /work \
  "$IMAGEN_AWS" --endpoint-url http://localhost:8333 "$@"
