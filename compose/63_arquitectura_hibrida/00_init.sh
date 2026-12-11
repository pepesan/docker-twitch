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

# Garage UI lee el token de administración de Garage desde este fichero (solo en volumes/, nunca en el repo).
# La configuración de Garage UI debe usar el mismo token que garage.toml: se regenera si no coincide.
admin=$(sed -n 's/^admin_token = "\(.*\)"$/\1/p' volumes/garage/garage.toml)
if [ ! -f volumes/garage-ui/config.yaml ] || ! grep -qF "admin_token: \"$admin\"" volumes/garage-ui/config.yaml; then
  mkdir -p volumes/garage-ui/data
  printf 'server:\n  host: "0.0.0.0"\n  port: 8080\ngarage:\n  endpoint: "http://garage:3900"\n  admin_endpoint: "http://garage:3903"\n  admin_token: "%s"\n  region: "garage"\n' "$admin" > volumes/garage-ui/config.yaml
  chmod 600 volumes/garage-ui/config.yaml
  echo "Creado volumes/garage-ui/config.yaml"
fi
echo "Volúmenes listos en ./volumes"
