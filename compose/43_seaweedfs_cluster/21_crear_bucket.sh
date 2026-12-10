#!/usr/bin/env bash
# Crea el bucket "lago" en el cluster con la AWS CLI (./aws.sh).
# Idempotente: si el bucket ya existe, no intenta crearlo de nuevo.
set -euo pipefail
cd "$(dirname "$0")"

BUCKET=lago

if ./aws.sh s3api head-bucket --bucket "$BUCKET" >/dev/null 2>&1; then
  echo "El bucket $BUCKET ya existe; no se vuelve a crear."
else
  ./aws.sh s3 mb "s3://$BUCKET"
fi
