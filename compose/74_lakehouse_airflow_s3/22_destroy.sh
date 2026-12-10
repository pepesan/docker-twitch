#!/bin/bash
# Para el laboratorio y borra los volúmenes con datos (origen, Garage, metadatos de Airflow y logs).
# Conserva .env y el fichero de credenciales de Garage hasta que se borran con este mismo script.
set -e
cd "$(dirname "$0")"

docker compose down -v --remove-orphans
docker run --rm -v "$PWD/volumes:/datos" alpine:3.21 sh -c 'rm -rf /datos/* /datos/.[!.]* 2>/dev/null || true'
rm -f .env
echo "Laboratorio destruido."
