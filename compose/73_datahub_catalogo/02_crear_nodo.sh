#!/bin/bash
# Espera a que Garage responda y asigna el rol de almacenamiento del nodo (1 GB, zona dc1).
# Si el nodo ya tiene rol, no hace nada. Requiere ./01_launch.sh.
set -e
cd "$(dirname "$0")"

G="docker compose -p datahub_catalogo --env-file volumes/datahub.env exec -T garage /garage -c /etc/garage.toml"
echo -n "Esperando a Garage"
for i in $(seq 1 30); do
  if $G status >/dev/null 2>&1; then
    echo " ... listo"
    break
  fi
  echo -n "."
  sleep 2
  if [ "$i" = 30 ]; then
    echo " ... Garage no responde tras 60 segundos. Ejecute antes ./01_launch.sh" >&2
    exit 1
  fi
done

if $G status | grep -q 'NO ROLE'; then
  ID=$($G status | grep -Eo '^[0-9a-f]{16}' | head -1)
  $G layout assign "$ID" -z dc1 -c 1G
  $G layout apply --version 1
  echo "Nodo $ID configurado con 1 GB."
else
  echo "El nodo ya tiene rol asignado."
fi
echo "Siguiente paso: ./03_crear_claves.sh"
