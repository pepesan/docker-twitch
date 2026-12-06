#!/bin/bash
# Crea la clave `practica` y guarda sus credenciales en volumes/garage/practica.env
# (fichero local, con permisos 600 y fuera del repositorio).
set -e
cd "$(dirname "$0")"

FICHERO=volumes/garage/practica.env
if [ -f "$FICHERO" ]; then
  echo "Ya existe $FICHERO; no se crea otra clave. Para rehacerla, ./20_destroy.sh y ./01_launch.sh."
  exit 0
fi

G="docker compose exec -T garage /garage -c /etc/garage.toml"
SALIDA=$($G key create practica)
KEY_ID=$(echo "$SALIDA" | sed -n 's/^.*Key ID: *//p' | head -1)
SECRET_KEY=$(echo "$SALIDA" | sed -n 's/^.*Secret key: *//p' | head -1)
if [ -z "$KEY_ID" ] || [ -z "$SECRET_KEY" ]; then
  echo "No se pudieron leer KEY_ID y SECRET_KEY de la salida de Garage:" >&2
  echo "$SALIDA" >&2
  exit 1
fi

umask 077
printf 'KEY_ID=%s\nSECRET_KEY=%s\n' "$KEY_ID" "$SECRET_KEY" > "$FICHERO"
echo "Clave 'practica' creada. Credenciales guardadas en $FICHERO (no versionado)."
