#!/bin/bash
# Prepara la zona de llegada, el lake y los logs (volumes/). Idempotente.
# Airflow escribe como usuario 50000; los directorios se abren con un contenedor
# alpine para no necesitar sudo ni nada instalado en el host.
set -e
cd "$(dirname "$0")"

# Secretos de laboratorio de Airflow: se generan una vez en .env (no versionado).
if [ ! -f .env ]; then
  {
    echo "AIRFLOW_INTERNAL_API_SECRET_KEY=$(docker run --rm alpine:3.21 sh -c 'head -c 32 /dev/urandom | od -An -tx1 | tr -d " \n"')"
    echo "AIRFLOW_JWT_SECRET=$(docker run --rm alpine:3.21 sh -c 'head -c 32 /dev/urandom | od -An -tx1 | tr -d " \n"')"
  } > .env
  echo "Creado .env con secretos de laboratorio"
fi

mkdir -p ./volumes/lake/landing ./volumes/lake/raw ./volumes/logs
docker run --rm -v "$PWD/volumes:/datos" alpine:3.21 chmod -R 777 /datos
echo "Directorios listos en ./volumes (lake/landing, lake/raw, logs)"
