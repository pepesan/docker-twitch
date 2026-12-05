#!/bin/bash
# Para y elimina los contenedores y los volúmenes, y borra los datos de ./volumes/
set -e
cd "$(dirname "$0")"

docker compose -p data_warehouse --profile etl down -v --remove-orphans

# Los datos los escriben los contenedores (usuario mysql/postgres), así que se borran
# desde un contenedor, sin sudo. Se usa la imagen de MySQL ya descargada.
if [ -d ./volumes ]; then
  docker run --rm --entrypoint sh -v "$PWD/volumes:/datos" mysql:8.4.13 \
    -c 'rm -rf /datos/mysql /datos/postgres'
  rmdir ./volumes 2>/dev/null || true
fi

echo "Entorno destruido. Para empezar de cero: ./01_launch.sh"
