#!/bin/bash
# Genera en .env los dos secretos de Airflow que lee compose.yaml. Es idempotente: si .env ya existe, no lo toca.
set -e
cd "$(dirname "$0")"

if [ -f .env ]; then
  echo "Ya existe .env; se reutilizan sus secretos."
  exit 0
fi
{
  echo "AIRFLOW_INTERNAL_API_SECRET_KEY=$(docker run --rm alpine:3.21 sh -c 'head -c 32 /dev/urandom | od -An -tx1 | tr -d " \n"')"
  echo "AIRFLOW_JWT_SECRET=$(docker run --rm alpine:3.21 sh -c 'head -c 32 /dev/urandom | od -An -tx1 | tr -d " \n"')"
} > .env
chmod 600 .env
echo "Creado .env con secretos de laboratorio. Siguiente paso: ./00b_configuracion_garage.sh"
