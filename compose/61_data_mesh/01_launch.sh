#!/bin/bash
# Levanta los dominios (cada uno con su base de datos), espera a que estén sanos
# y ejecuta la plataforma: validación de contratos y producto de consumo.
set -e
cd "$(dirname "$0")"

./00_init.sh

docker compose -p data_mesh up -d --wait tributos_postgres urbanismo_mysql

docker compose -p data_mesh --profile jobs run --rm --build plataforma \
  python /app/scripts/plataforma_datos.py todo

echo
echo "Dominios:"
echo "  tributos (PostgreSQL):    localhost:5437  base tributos, usuario tributos"
echo "  urbanismo (MySQL):      localhost:3317  base urbanismo, usuario etl"
echo "Catálogo:  ./volumes/salida/catalogo.md"
echo "Producto de consumo: ./volumes/salida/resolucion_por_distrito.csv"
