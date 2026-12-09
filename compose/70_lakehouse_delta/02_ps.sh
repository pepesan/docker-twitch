#!/bin/bash
# Muestra el historial de versiones (commits) de la tabla silver.liquidaciones
set -e
cd "$(dirname "$0")"
docker compose -p lakehouse_delta --profile jobs run --rm spark /opt/spark/bin/spark-sql --master spark://spark-master:7077 \
  -e "DESCRIBE HISTORY delta.\`s3a://lakehouse/warehouse/silver/liquidaciones\`;"
