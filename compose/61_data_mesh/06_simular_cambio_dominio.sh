#!/bin/bash
# Actividad nueva en el dominio logística (30 envíos), y regeneración del producto de consumo
set -e
cd "$(dirname "$0")"
docker compose -p data_mesh exec -T logistica_mysql \
  sh -c 'mysql -uetl -p"$MYSQL_PASSWORD" logistica' < scripts/cambio_logistica.sql
./05_consultas.sh
