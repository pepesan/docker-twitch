#!/bin/bash
# Actividad nueva en el dominio urbanismo (30 expedientes), y regeneración del producto de consumo
set -e
cd "$(dirname "$0")"
docker compose -p data_mesh exec -T urbanismo_mysql \
  sh -c 'mysql -uetl -p"$MYSQL_PASSWORD" urbanismo' < scripts/cambio_urbanismo.sql
./04_consultas.sh
