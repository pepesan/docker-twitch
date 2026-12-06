#!/bin/bash
# Simula actividad nueva en el OLTP (30 liquidaciones) y recarga el DW para verla en el análisis
set -e
cd "$(dirname "$0")"
docker compose -p data_warehouse exec -T oltp_mysql \
  sh -c 'mysql -uetl -p"$MYSQL_PASSWORD" ayuntamiento' < scripts/nuevas_liquidaciones.sql
./04_cargar_dw.sh
