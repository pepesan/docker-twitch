#!/bin/bash
# Actividad nueva en el dominio urbanismo: inserta 30 expedientes. No regenera el producto de consumo:
# para verlo, ejecutar ./03_consultas.sh
set -e
cd "$(dirname "$0")"
docker compose -p data_mesh exec -T urbanismo_mysql \
  sh -c 'mysql -uetl -p"$MYSQL_PASSWORD" urbanismo' < scripts/cambio_urbanismo.sql
