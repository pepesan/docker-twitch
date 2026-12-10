#!/bin/bash
# Configura el nodo de Garage, crea el bucket lakehouse y dos claves de acceso:
#   - practica: lectura y escritura. La usan Spark (driver y ejecutores) para escribir las tablas Iceberg.
#   - lector: solo lectura. La usa ./aws.sh para inspeccionar el bucket sin poder modificarlo.
# Las credenciales se guardan en volumes/garage/ (permisos 600, no versionado) con los nombres
# que lee el entorno de AWS CLI y de Spark (AWS_ACCESS_KEY_ID y AWS_SECRET_ACCESS_KEY).
# Es idempotente. Requiere Garage levantado (lo hace ./01_arrancar_garage.sh).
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

# 1. Capacidad del nodo (solo si aún no tiene rol)
if $G status | grep -q 'NO ROLE'; then
  ID=$($G status | grep -Eo '^[0-9a-f]{16}' | head -1)
  $G layout assign "$ID" -z dc1 -c 1G
  $G layout apply --version 1
  echo "Nodo $ID configurado con 1 GB."
else
  echo "El nodo ya tiene rol asignado."
fi

# 2. Claves de acceso
crea_clave practica volumes/garage/practica.env
crea_clave lector volumes/garage/lector.env

# 3. Bucket y permisos: practica escribe; lector solo lee
if $G bucket list | grep -q lakehouse; then
  echo "El bucket lakehouse ya existe."
else
  $G bucket create lakehouse
fi
$G bucket allow lakehouse --key practica --read --write --owner
$G bucket allow lakehouse --key lector --read
echo "Bucket lakehouse listo (practica: lectura y escritura; lector: solo lectura)."
