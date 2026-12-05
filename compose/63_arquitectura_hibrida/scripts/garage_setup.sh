#!/bin/bash
# Prepara Garage: layout de un nodo, clave de laboratorio y bucket del lago.
# Es idempotente: cada paso se comprueba antes de hacerlo.
set -e
cd "$(dirname "$0")/.."
. .env

G="docker compose -p hibrida_63 exec -T garage /garage -c /etc/garage.toml"

for _ in $(seq 1 30); do
  $G status >/dev/null 2>&1 && break
  sleep 2
done

if ! $G layout show 2>/dev/null | grep -q 'dc1'; then
  NODO=$($G status | grep -oE '^[0-9a-f]{16}' | head -1)
  $G layout assign -z dc1 -c 1G "$NODO"
  $G layout apply --version 1
  sleep 2
fi

$G key info "$GARAGE_KEY_ID" >/dev/null 2>&1 || $G key import --yes "$GARAGE_KEY_ID" "$GARAGE_KEY_SECRET"
$G bucket info "$GARAGE_BUCKET" >/dev/null 2>&1 || $G bucket create "$GARAGE_BUCKET"
$G bucket allow --read --write --owner "$GARAGE_BUCKET" --key "$GARAGE_KEY_ID" >/dev/null
echo "Garage listo: bucket $GARAGE_BUCKET, clave $GARAGE_KEY_ID"
