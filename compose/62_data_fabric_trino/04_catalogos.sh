#!/bin/bash
# Descubrimiento: catálogos, esquemas y tablas que Trino ve en cada fuente
set -e
cd "$(dirname "$0")"
docker compose -p data_fabric exec -T trino trino --execute "
SHOW CATALOGS;
SHOW TABLES FROM ventas.public;
SHOW TABLES FROM logistica.logistica;
"
