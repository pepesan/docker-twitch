#!/bin/bash
# Levanta solo los contenedores de los dos dominios (PostgreSQL de tributos y MySQL de urbanismo)
# y espera a que estén sanos. Los pasos del ejemplo son scripts aparte: 02 a 06.
set -e
cd "$(dirname "$0")"

if [ ! -d ./volumes/tributos ] || [ ! -d ./volumes/urbanismo ]; then
  echo "Faltan los directorios de datos. Ejecuta antes ./00_init.sh" >&2
  exit 1
fi

docker compose -p data_mesh up -d --wait tributos_postgres urbanismo_mysql

echo
echo "Dominios:"
echo "  tributos (PostgreSQL):    localhost:5437  base tributos, usuario tributos"
echo "  urbanismo (MySQL):      localhost:3317  base urbanismo, usuario etl"
