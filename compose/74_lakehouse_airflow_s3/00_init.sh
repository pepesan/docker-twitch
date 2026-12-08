#!/bin/bash
# Prepara volumes/ (Garage, Garage UI, logs, origen), los secretos de Airflow en .env y la configuración de Garage.
# Es idempotente: no regenera secretos que ya existen.
set -e
cd "$(dirname "$0")"

if [ ! -f .env ]; then
  {
    echo "AIRFLOW_INTERNAL_API_SECRET_KEY=$(docker run --rm alpine:3.21 sh -c 'head -c 32 /dev/urandom | od -An -tx1 | tr -d " \n"')"
    echo "AIRFLOW_JWT_SECRET=$(docker run --rm alpine:3.21 sh -c 'head -c 32 /dev/urandom | od -An -tx1 | tr -d " \n"')"
  } > .env
  chmod 600 .env
  echo "Creado .env con secretos de laboratorio"
fi

mkdir -p volumes/garage/meta volumes/garage/data volumes/garage-ui/data volumes/logs volumes/origen
# Permisos para los usuarios de los contenedores (sin sudo en el host)
docker run --rm -v "$PWD/volumes:/datos" alpine:3.21 chmod -R 777 /datos

if [ ! -f volumes/garage/garage.toml ]; then
  rpc=$(docker run --rm alpine:3.21 sh -c 'head -c 32 /dev/urandom | od -An -tx1 | tr -d " \n"')
  admin=$(docker run --rm alpine:3.21 sh -c 'head -c 32 /dev/urandom | od -An -tx1 | tr -d " \n"')
  sed -e "s|__RPC_SECRET__|$rpc|" -e "s|__ADMIN_TOKEN__|$admin|" config/garage.toml.tpl > volumes/garage/garage.toml
  chmod 600 volumes/garage/garage.toml
  printf 'server:\n  host: "0.0.0.0"\n  port: 8080\ngarage:\n  endpoint: "http://garage:3900"\n  admin_endpoint: "http://garage:3903"\n  admin_token: "%s"\n  region: "garage"\n' "$admin" > volumes/garage-ui/config.yaml
  chmod 600 volumes/garage-ui/config.yaml
  echo "Creados volumes/garage/garage.toml y volumes/garage-ui/config.yaml (secretos aleatorios)"
fi
echo "Configuración lista en ./volumes"
