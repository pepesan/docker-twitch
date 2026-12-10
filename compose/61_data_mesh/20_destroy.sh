#!/bin/bash
# Elimina contenedores, volúmenes y datos de cada dominio, de Garage y de la salida (volumes/).
# Los ficheros los escriben los contenedores como root: se borran desde una imagen ya descargada.
set -e
cd "$(dirname "$0")"

docker compose -p data_mesh --profile jobs down -v --remove-orphans

if [ -d ./volumes ]; then
  docker run --rm --user root --entrypoint sh -v "$PWD/volumes:/datos" mysql:8.4.13 \
    -c 'rm -rf /datos/tributos /datos/urbanismo /datos/salida /datos/garage /datos/garage-ui'
  rmdir ./volumes 2>/dev/null || true
fi

echo "Malla de datos destruida. Para empezar de cero: ./00_init.sh y ./01_launch.sh"
