#!/bin/bash
# Configura el nodo de Garage, crea el bucket lakehouse y la clave de acceso.
# Las credenciales se guardan en volumes/garage/s3.env (permisos 600, no versionado) y las leen aws.sh y Airflow.
set -e
cd "$(dirname "$0")"

G="docker compose exec -T garage /garage -c /etc/garage.toml"

if $G status | grep -q 'NO ROLE'; then
  ID=$($G status | grep -Eo '^[0-9a-f]{16}' | head -1)
  $G layout assign "$ID" -z dc1 -c 1G
  $G layout apply --version 1
  echo "Nodo $ID configurado con 1 GB."
else
  echo "El nodo ya tiene rol asignado."
fi

FICHERO=volumes/garage/s3.env
if [ -f "$FICHERO" ]; then
  echo "Ya existe $FICHERO; se reutiliza la clave lakehouse."
else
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
  echo "Clave lakehouse creada. Credenciales en $FICHERO (no versionado)."
fi

if $G bucket list | grep -q lakehouse; then
  echo "El bucket lakehouse ya existe."
else
  $G bucket create lakehouse
fi
$G bucket allow lakehouse --key lakehouse --read --write --owner
echo "Bucket lakehouse listo."
