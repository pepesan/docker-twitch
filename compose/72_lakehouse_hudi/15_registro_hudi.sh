#!/bin/bash
# Muestra el timeline de Hudi de silver.liquidaciones y los ficheros escritos por cada commit:
#   _hoodie_file_name = fichero Parquet escrito por cada commit, con sus filas
# Uso: ./15_registro_hudi.sh
set -e
cd "$(dirname "$0")"

TIMELINE=s3://lakehouse/warehouse/silver/liquidaciones/.hoodie/timeline

echo "== Timeline (.hoodie/timeline)"
./aws.sh s3 ls "$TIMELINE/" | awk '{print $4}' | sort

echo
echo "== Ficheros escritos por cada commit (lectura de la tabla con Hudi)"
docker compose -p lakehouse_hudi --profile jobs run --rm -T spark \
  /opt/spark/bin/spark-submit --master spark://spark-master:7077 /app/scripts/registro_hudi.py 2>/dev/null \
  | grep -E "_hoodie|parquet|^\+|^\|" | cut -c1-160
