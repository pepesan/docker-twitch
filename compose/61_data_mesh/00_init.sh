#!/bin/bash
# Prepara el ejemplo antes del primer arranque: directorios de datos de cada dominio, de la salida de la
# plataforma y de Garage, y la configuración de Garage y de Garage UI con secretos aleatorios.
# Es idempotente: no regenera lo que ya existe.
set -e
cd "$(dirname "$0")"

mkdir -p ./volumes/tributos ./volumes/urbanismo ./volumes/salida
mkdir -p volumes/garage/meta volumes/garage/data volumes/garage-ui/data
# Permisos para los usuarios de los contenedores de Garage (sin sudo en el host)
docker run --rm -v "$PWD/volumes/garage:/datos" -v "$PWD/volumes/garage-ui:/ui" alpine:3.21 \
  sh -c 'chmod -R 777 /datos /ui'

if [ ! -f volumes/garage/garage.toml ]; then
  rpc=$(docker run --rm alpine:3.21 sh -c 'head -c 32 /dev/urandom | od -An -tx1 | tr -d " \n"')
  admin=$(docker run --rm alpine:3.21 sh -c 'head -c 32 /dev/urandom | od -An -tx1 | tr -d " \n"')
  sed -e "s|__RPC_SECRET__|$rpc|" -e "s|__ADMIN_TOKEN__|$admin|" config/garage/garage.toml.tpl > volumes/garage/garage.toml
  chmod 600 volumes/garage/garage.toml
  # Garage UI lee el token de administración de este fichero (solo en volumes/, nunca en el repo)
  printf 'server:\n  host: "0.0.0.0"\n  port: 8080\ngarage:\n  endpoint: "http://garage:3900"\n  admin_endpoint: "http://garage:3903"\n  admin_token: "%s"\n  region: "garage"\n' "$admin" > volumes/garage-ui/config.yaml
  chmod 600 volumes/garage-ui/config.yaml
  echo "Creados volumes/garage/garage.toml y volumes/garage-ui/config.yaml (secretos aleatorios)"
fi
echo "Preparación lista en ./volumes. Siguiente paso: ./01_launch.sh"
