#!/bin/bash
# Asigna el rol de almacenamiento del nodo de Garage (1 GB, zona dc1). Si el nodo ya tiene rol, no hace nada.
# Requiere Garage levantado (./01_arrancar_garage.sh).
set -e
cd "$(dirname "$0")"

G="docker compose -p lakehouse_hudi exec -T garage /garage -c /etc/garage.toml"
if ! $G status >/dev/null 2>&1; then
  echo "Garage no responde. Ejecute antes ./01_arrancar_garage.sh" >&2
  exit 1
fi

if $G status | grep -q 'NO ROLE'; then
  ID=$($G status | grep -Eo '^[0-9a-f]{16}' | head -1)
  $G layout assign "$ID" -z dc1 -c 1G
  $G layout apply --version 1
  echo "Nodo $ID configurado con 1 GB."
else
  echo "El nodo ya tiene rol asignado."
fi
echo "Siguiente paso: ./03_crear_claves.sh"
