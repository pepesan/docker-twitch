#!/bin/bash
# Configura el alias `garage` de mc con las credenciales de 06_create_key.sh
set -e
cd "$(dirname "$0")"

FICHERO=volumes/garage/practica.env
if [ ! -f "$FICHERO" ]; then
  echo "Falta $FICHERO. Ejecuta antes ./06_create_key.sh" >&2
  exit 1
fi
. "$FICHERO"
mc alias set garage http://localhost:3900 "$KEY_ID" "$SECRET_KEY" --api S3v4
