#!/bin/bash
# Levanta solo los contenedores: los dos dominios, Adminer, Garage y Garage UI. Espera a que los dominios estén sanos.
# No configura nada: el nodo, la clave y el bucket son ./02_crear_nodo.sh, ./03_crear_claves.sh y ./04_crear_bucket.sh.
set -e
cd "$(dirname "$0")"

if [ ! -f volumes/garage/garage.toml ] || [ ! -d ./volumes/tributos ] || [ ! -d ./volumes/urbanismo ]; then
  echo "Faltan los directorios o la configuración de Garage. Ejecuta antes ./00_init.sh" >&2
  exit 1
fi

docker compose -p data_mesh up -d --wait tributos_postgres urbanismo_mysql adminer garage garage-ui

echo
echo "Dominios:"
echo "  tributos (PostgreSQL):    localhost:5437  base tributos, usuario tributos"
echo "  urbanismo (MySQL):      localhost:3317  base urbanismo, usuario etl"
echo "Adminer:                  http://localhost:8087"
echo "Garage UI:                http://localhost:8090"
echo "Siguiente paso: ./02_crear_nodo.sh"
