#!/bin/bash
# Crea las dos claves de acceso a Garage y las guarda en volumes/garage/ (permisos 600, no versionadas):
#   - practica: lectura y escritura. La usan Spark (driver y ejecutores) para escribir las tablas Hudi.
#   - lector: solo lectura. La usa ./aws.sh para inspeccionar el bucket sin poder modificarlo.
# Es idempotente: si el fichero de una clave ya existe, la reutiliza. Requiere Garage levantado (./01_arrancar_garage.sh).
set -e
cd "$(dirname "$0")"

G="docker compose -p lakehouse_hudi exec -T garage /garage -c /etc/garage.toml"

# crea_clave NOMBRE FICHERO: crea la clave si el fichero no existe y la guarda en FICHERO
crea_clave() {
  local nombre=$1 fichero=$2
  if [ -f "$fichero" ]; then
    echo "Ya existe $fichero; se reutiliza la clave $nombre."
    return
  fi
  local salida key_id secret_key
  salida=$($G key create "$nombre")
  key_id=$(echo "$salida" | sed -n 's/^.*Key ID: *//p' | head -1)
  secret_key=$(echo "$salida" | sed -n 's/^.*Secret key: *//p' | head -1)
  if [ -z "$key_id" ] || [ -z "$secret_key" ]; then
    echo "No se pudieron leer la clave y el secreto de la salida de Garage:" >&2
    echo "$salida" >&2
    exit 1
  fi
  umask 077
  printf 'AWS_ACCESS_KEY_ID=%s\nAWS_SECRET_ACCESS_KEY=%s\n' "$key_id" "$secret_key" > "$fichero"
  echo "Clave $nombre creada. Credenciales en $fichero (no versionado)."
}

crea_clave practica volumes/garage/practica.env
crea_clave lector volumes/garage/lector.env
echo "Siguiente paso: ./04_crear_bucket.sh"
