#!/bin/bash
# Prepara el directorio de datos y la configuración de Garage.
# Es idempotente: si volumes/garage/garage.toml ya existe, conserva su secreto.
set -e
cd "$(dirname "$0")"

mkdir -p data volumes/garage
sudo chmod 777 data

# rpc_secret aleatorio, generado en local y nunca versionado
if [ ! -f volumes/garage/garage.toml ]; then
  rpc=$(openssl rand -hex 32)
  sed -e "s|__RPC_SECRET__|$rpc|" config/garage.toml.tpl > volumes/garage/garage.toml
  chmod 600 volumes/garage/garage.toml
  echo "Creado volumes/garage/garage.toml con un rpc_secret aleatorio"
fi
echo "Configuración lista en ./volumes/garage"
