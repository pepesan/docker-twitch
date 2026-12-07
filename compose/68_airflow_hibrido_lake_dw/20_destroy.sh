#!/bin/bash
# Elimina contenedores, las bases de datos (metadatos y DW) y el lake (volumes/).
set -e
cd "$(dirname "$0")"

# down no usa los secretos, pero Compose exige valores no vacíos si .env no existe.
AIRFLOW_INTERNAL_API_SECRET_KEY=no-usado AIRFLOW_JWT_SECRET=no-usado docker compose down -v --remove-orphans
if [ -d ./volumes ]; then
  docker run --rm -v "$PWD:/trabajo" alpine:3.21 rm -rf /trabajo/volumes
fi
rm -f .env
echo "Ejemplo 68 destruido. Para empezar de cero: ./01_launch.sh"
