#!/bin/bash
# Muestra el resultado: los ficheros del resumen en el bucket y su contenido leído con Spark.
set -e
cd "$(dirname "$0")"

./aws.sh s3 ls s3://data-lake/resumen/ventas_por_categoria/

set -a; . volumes/garage/practica.env; set +a
docker compose run --rm spark /opt/spark/bin/spark-submit \
  --master spark://spark-master:7077 \
  --conf "spark.hadoop.fs.s3a.access.key=$KEY_ID" \
  --conf "spark.hadoop.fs.s3a.secret.key=$SECRET_KEY" \
  /app/scripts/leer_resumen.py
