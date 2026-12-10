#!/bin/bash
# Muestra las tablas del catálogo Iceberg y las instantáneas de la tabla silver
set -e
cd "$(dirname "$0")"
. ./comprobar_lakehouse.sh
docker compose -p lakehouse_iceberg --profile jobs run --rm spark /opt/spark/bin/spark-sql --master spark://spark-master:7077 \
  -e "SHOW NAMESPACES IN lh; SHOW TABLES IN lh.silver; SELECT snapshot_id, committed_at, operation FROM lh.silver.liquidaciones.snapshots;"
