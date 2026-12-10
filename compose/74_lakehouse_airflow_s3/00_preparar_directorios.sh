#!/bin/bash
# Crea los directorios de volumes/ y les da permisos para los usuarios de los contenedores (sin sudo en el host).
# Es idempotente.
set -e
cd "$(dirname "$0")"

mkdir -p volumes/garage/meta volumes/garage/data volumes/garage-ui/data volumes/logs volumes/origen
docker run --rm -v "$PWD/volumes:/datos" alpine:3.21 chmod -R 777 /datos
echo "Directorios listos en ./volumes. Siguiente paso: ./00a_generar_secretos_airflow.sh"
