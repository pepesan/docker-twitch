#!/bin/bash
# Crea la clave de acceso S3 "plataforma" y la guarda en volumes/garage/s3.env (no versionado).
# Es idempotente: si s3.env ya existe, reutiliza la clave. Requiere Garage levantado (./01_launch.sh).
set -e
cd "$(dirname "$0")"

G="docker compose -p datahub_catalogo --env-file volumes/datahub.env exec -T garage /garage -c /etc/garage.toml"
FICHERO=volumes/garage/s3.env
if [ -f "$FICHERO" ]; then
  echo "Ya existe $FICHERO; se reutiliza la clave plataforma."
  echo "Siguiente paso: ./04_crear_bucket.sh"
  exit 0
fi
SALIDA=$($G key create plataforma)
KEY_ID=$(echo "$SALIDA" | sed -n 's/^.*Key ID: *//p' | head -1)
SECRET_KEY=$(echo "$SALIDA" | sed -n 's/^.*Secret key: *//p' | head -1)
if [ -z "$KEY_ID" ] || [ -z "$SECRET_KEY" ]; then
  echo "No se pudieron leer KEY_ID y SECRET_KEY de la salida de Garage:" >&2
  echo "$SALIDA" >&2
  exit 1
fi
umask 077
printf 'KEY_ID=%s\nSECRET_KEY=%s\n' "$KEY_ID" "$SECRET_KEY" > "$FICHERO"
chmod 600 "$FICHERO"
echo "Clave plataforma creada. Credenciales en $FICHERO (no versionado). Siguiente paso: ./04_crear_bucket.sh"
