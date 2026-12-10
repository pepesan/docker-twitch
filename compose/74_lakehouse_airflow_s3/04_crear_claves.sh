#!/bin/bash
# Crea la clave de acceso S3 "lakehouse" y la guarda en volumes/garage/s3.env (permisos 644 para el usuario airflow).
# Es idempotente: si s3.env ya existe, reutiliza la clave. Requiere Garage levantado (./02_arrancar_garage.sh).
set -e
cd "$(dirname "$0")"

G="docker compose exec -T garage /garage -c /etc/garage.toml"
FICHERO=volumes/garage/s3.env
if [ -f "$FICHERO" ]; then
  echo "Ya existe $FICHERO; se reutiliza la clave lakehouse."
  echo "Siguiente paso: ./05_crear_bucket.sh"
  exit 0
fi
SALIDA=$($G key create lakehouse)
KEY_ID=$(echo "$SALIDA" | sed -n 's/^.*Key ID: *//p' | head -1)
SECRET_KEY=$(echo "$SALIDA" | sed -n 's/^.*Secret key: *//p' | head -1)
if [ -z "$KEY_ID" ] || [ -z "$SECRET_KEY" ]; then
  echo "No se pudieron leer KEY_ID y SECRET_KEY de la salida de Garage:" >&2
  echo "$SALIDA" >&2
  exit 1
fi
umask 077
printf 'KEY_ID=%s\nSECRET_KEY=%s\n' "$KEY_ID" "$SECRET_KEY" > "$FICHERO"
# El usuario airflow del contenedor (uid 50000) debe poder leerlo al hacer source en el spark-submit.
# Es una clave de laboratorio, en volumes/ (no versionado) y se borra con 20_destroy.sh.
chmod 644 "$FICHERO"
echo "Clave lakehouse creada. Credenciales en $FICHERO (no versionado). Siguiente paso: ./05_crear_bucket.sh"
