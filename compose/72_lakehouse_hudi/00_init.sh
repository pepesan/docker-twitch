#!/bin/bash
# Prepara los directorios de datos y la configuración de Garage antes del primer arranque.
# Es idempotente: si volumes/garage/garage.toml ya existe, conserva su secreto.
set -e
cd "$(dirname "$0")"

mkdir -p ./volumes/raw ./volumes/garage/meta ./volumes/garage/data ./volumes/garage-ui
# Permisos de los directorios de datos desde Docker (sin sudo en el host)
docker run --rm -v "$PWD/volumes/garage:/g" alpine:3.21 chmod -R 777 /g

# rpc_secret y token de administración aleatorios, generados en local y nunca versionados
if [ ! -f volumes/garage/garage.toml ]; then
  rpc=$(docker run --rm alpine:3.21 sh -c 'head -c 32 /dev/urandom | od -An -tx1 | tr -d " \n"')
  admin=$(docker run --rm alpine:3.21 sh -c 'head -c 32 /dev/urandom | od -An -tx1 | tr -d " \n"')
  sed -e "s|__RPC_SECRET__|$rpc|" -e "s|__ADMIN_TOKEN__|$admin|" config/garage.toml.tpl > volumes/garage/garage.toml
  chmod 600 volumes/garage/garage.toml
  # Garage UI lee el token de administración de este fichero (solo en volumes/, nunca en el repo)
  printf 'server:\n  host: "0.0.0.0"\n  port: 8080\ngarage:\n  endpoint: "http://garage:3900"\n  admin_endpoint: "http://garage:3903"\n  admin_token: "%s"\n  region: "garage"\n' "$admin" > volumes/garage-ui/config.yaml
  chmod 600 volumes/garage-ui/config.yaml
  echo "Creados volumes/garage/garage.toml y volumes/garage-ui/config.yaml (secretos aleatorios)"
fi
echo "Listo. Directorios en ./volumes/ (raw, garage, garage-ui). Siguiente paso: ./01_arrancar_garage.sh"
