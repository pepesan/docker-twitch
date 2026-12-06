#!/bin/bash
# Obtiene el ID del nodo de la salida de `garage status` y le asigna capacidad.
set -e
cd "$(dirname "$0")"

G="docker compose exec -T garage /garage -c /etc/garage.toml"
ID=$($G status | grep -Eo '^[0-9a-f]{16}' | head -1)
if [ -z "$ID" ]; then
  echo "No se encuentra el ID del nodo. ¿Está Garage arriba? (./01_launch.sh)" >&2
  exit 1
fi
echo "ID del nodo: $ID"

$G layout assign "$ID" -z dc1 -c 1G
$G layout apply --version 1
$G status
