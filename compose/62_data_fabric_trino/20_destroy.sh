#!/bin/bash
# Elimina contenedores y datos (volumes/). Los ficheros los escriben las fuentes como root.
set -e
cd "$(dirname "$0")"

docker compose -p data_fabric down -v --remove-orphans

if [ -d ./volumes ]; then
  docker run --rm --user root --entrypoint sh -v "$PWD/volumes:/datos" mysql:8.4.13 \
    -c 'rm -rf /datos/tributos /datos/urbanismo'
  rmdir ./volumes 2>/dev/null || true
fi

echo "Capa de virtualización destruida. Para empezar de cero: ./01_launch.sh"
