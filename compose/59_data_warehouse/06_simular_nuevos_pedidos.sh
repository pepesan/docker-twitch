#!/bin/bash
# Simula actividad nueva en el OLTP (30 pedidos) y recarga el DW para verla en el análisis
set -e
cd "$(dirname "$0")"
docker compose -p data_warehouse exec -T oltp_mysql \
  sh -c 'mysql -uetl -p"$MYSQL_PASSWORD" ventas' < scripts/nuevos_pedidos.sql
./04_cargar_dw.sh
