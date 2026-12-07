#!/bin/bash
# Configura el nodo, crea la clave "practica" y el bucket data-lake con permisos para esa clave.
# Las credenciales se guardan en volumes/garage/practica.env (permisos 600, no versionado).
set -e
cd "$(dirname "$0")"

G="docker compose exec -T garage /garage -c /etc/garage.toml"

# 1. Capacidad del nodo (solo si aún no tiene rol)
if $G status | grep -q 'NO ROLE'; then
  ID=$($G status | grep -Eo '^[0-9a-f]{16}' | head -1)
  $G layout assign "$ID" -z dc1 -c 1G
  $G layout apply --version 1
  echo "Nodo $ID configurado con 1 GB."
else
  echo "El nodo ya tiene rol asignado."
fi

# 2. Clave de acceso (solo si no existe el fichero de credenciales)
FICHERO=volumes/garage/practica.env
if [ -f "$FICHERO" ]; then
  echo "Ya existe $FICHERO; se reutiliza la clave practica."
else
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
  echo "Clave practica creada. Credenciales en $FICHERO (no versionado)."
fi

# 3. Bucket y permisos
if $G bucket list | grep -q data-lake; then
  echo "El bucket data-lake ya existe."
else
  $G bucket create data-lake
fi
$G bucket allow data-lake --key practica --read --write --owner
echo "Bucket data-lake listo."
