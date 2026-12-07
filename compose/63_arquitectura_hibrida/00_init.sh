#!/bin/bash
# Prepara ./volumes y la configuración de Garage. Es idempotente:
# si garage.toml ya existe, conserva sus secretos.
set -e
cd "$(dirname "$0")"

# Credenciales de laboratorio de Garage: se generan una vez en .env (no versionado).
# openssl se ejecuta en un contenedor alpine: el host solo necesita Docker.
ossl() { docker run --rm alpine:3.21 sh -c "apk add -q --no-cache openssl >/dev/null && openssl $*"; }
if [ ! -f .env ]; then
  {
    echo "GARAGE_KEY_ID=GK$(ossl rand -hex 12)"
    echo "GARAGE_KEY_SECRET=$(ossl rand -hex 32)"
    echo "GARAGE_BUCKET=lakehouse"
  } > .env
  echo "Creado .env con credenciales de laboratorio"
fi

mkdir -p volumes/garage/meta volumes/garage/data volumes/landing/batch \
         volumes/landing/eventos volumes/landing/export volumes/postgres volumes/kafka

if [ ! -f volumes/garage/garage.toml ]; then
  rpc=$(ossl rand -hex 32)
  admin=$(ossl rand -base64 32)
  sed -e "s|__RPC_SECRET__|$rpc|" -e "s|__ADMIN_TOKEN__|$admin|" \
      config/garage/garage.toml.tpl > volumes/garage/garage.toml
  echo "Creado volumes/garage/garage.toml con secretos generados"
fi
echo "Volúmenes listos en ./volumes"
