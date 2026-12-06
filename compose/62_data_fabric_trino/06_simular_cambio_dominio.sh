#!/bin/bash
# Cambio en el origen (30 expedientes nuevos en MySQL) y consulta federada inmediata, sin ETL
set -e
cd "$(dirname "$0")"
echo "==> Expedientes antes del cambio:"
docker compose -p data_fabric exec -T trino trino --execute \
  "SELECT COUNT(*) AS expedientes FROM urbanismo.urbanismo.dp_expedientes"
docker compose -p data_fabric exec -T urbanismo_mysql \
  sh -c 'mysql -uetl -p"$MYSQL_PASSWORD" urbanismo' < scripts/cambio_urbanismo.sql > /dev/null 2>&1
echo "==> Expedientes después del cambio (misma consulta, sin recargar nada):"
docker compose -p data_fabric exec -T trino trino --execute \
  "SELECT COUNT(*) AS expedientes FROM urbanismo.urbanismo.dp_expedientes"
