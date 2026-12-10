#!/bin/bash
# Levanta el resto del stack: origen PostgreSQL, Spark (master y worker) y Airflow.
# Requiere ./03_crear_lago.sh: Airflow monta volumes/garage/s3.env, así que la clave debe existir antes.
# Es idempotente: docker compose up -d no recrea lo que ya está en marcha.
set -e
cd "$(dirname "$0")"

if [ ! -f volumes/garage/s3.env ]; then
  echo "Falta volumes/garage/s3.env. Ejecute antes ./03_crear_lago.sh" >&2
  exit 1
fi

docker compose up -d
echo "Stack levantado. Siguiente paso: ./05_esperar_airflow.sh"
