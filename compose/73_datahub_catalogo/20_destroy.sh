#!/bin/bash
# Elimina contenedores, volúmenes con nombre y datos de los dominios, de Garage, de la salida y los secretos de
# DataHub (volumes/). Los ficheros los escriben los contenedores como root: se borran desde una imagen ya descargada.
set -e
cd "$(dirname "$0")"

docker compose -p datahub_catalogo --env-file volumes/datahub.env --profile jobs down -v --remove-orphans 2>/dev/null || true

if [ -d ./volumes ]; then
  docker run --rm --user root --entrypoint sh -v "$PWD/volumes:/datos" mysql:8.4.13 \
    -c 'rm -rf /datos/tributos /datos/urbanismo /datos/salida /datos/garage /datos/garage-ui /datos/airflow /datos/datahub.env'
  rmdir ./volumes 2>/dev/null || true
fi

echo "Catálogo y malla destruidos. Para empezar de cero: ./00_init.sh y ./01_launch.sh"
