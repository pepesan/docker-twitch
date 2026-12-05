#!/bin/bash
# Cambio en el origen (30 envíos nuevos en MySQL) y consulta federada inmediata, sin ETL
set -e
cd "$(dirname "$0")"
echo "==> Envíos antes del cambio:"
docker compose -p data_fabric exec -T trino trino --execute \
  "SELECT COUNT(*) AS envios FROM logistica.logistica.dp_envios"
docker compose -p data_fabric exec -T logistica_mysql \
  sh -c 'mysql -uetl -p"$MYSQL_PASSWORD" logistica' < scripts/cambio_logistica.sql > /dev/null 2>&1
echo "==> Envíos después del cambio (misma consulta, sin recargar nada):"
docker compose -p data_fabric exec -T trino trino --execute \
  "SELECT COUNT(*) AS envios FROM logistica.logistica.dp_envios"
