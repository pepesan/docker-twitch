#!/bin/bash
# Elimina contenedores, volúmenes con nombre y datos del origen (volumes/).
# Los ficheros del origen los escribe el contenedor como root: se borran desde la imagen de PostgreSQL.
set -e
cd "$(dirname "$0")"

docker compose -p datahub_catalogo --env-file volumes/datahub.env --profile jobs down -v --remove-orphans 2>/dev/null || true

if [ -d ./volumes ]; then
  docker run --rm --user root --entrypoint sh -v "$PWD/volumes:/datos" postgres:19.0 \
    -c 'rm -rf /datos/tributos /datos/datahub.env'
  rmdir ./volumes 2>/dev/null || true
fi

echo "Catálogo DataHub destruido. Para empezar de cero: ./01_launch.sh"
