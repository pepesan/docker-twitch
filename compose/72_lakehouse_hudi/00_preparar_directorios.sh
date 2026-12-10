#!/bin/bash
# Crea los directorios de datos de volumes/ y da permisos para los usuarios de los contenedores (sin sudo en el host).
# Es idempotente.
set -e
cd "$(dirname "$0")"

mkdir -p ./volumes/raw ./volumes/garage/meta ./volumes/garage/data ./volumes/garage-ui
docker run --rm -v "$PWD/volumes/garage:/g" alpine:3.21 chmod -R 777 /g
echo "Directorios listos en ./volumes. Siguiente paso: ./00a_configuracion_garage.sh"
