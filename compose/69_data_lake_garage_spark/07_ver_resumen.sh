#!/bin/bash
# Muestra el resultado del job: los ficheros del resumen en el bucket y la tabla
# ventas-por-categoria leída desde el Parquet con Spark. Solo se muestra la tabla;
# las trazas de Spark se ocultan y, si la lectura falla, se muestran.
set -eo pipefail
cd "$(dirname "$0")"

echo "Ficheros del resumen en el bucket data-lake:"
./aws.sh s3 ls s3://data-lake/resumen/ventas_por_categoria/
echo

set -a; . volumes/garage/practica.env; set +a
SALIDA=$(docker compose run --rm spark /opt/spark/bin/spark-submit \
  --master spark://spark-master:7077 \
  --conf "spark.hadoop.fs.s3a.access.key=$KEY_ID" \
  --conf "spark.hadoop.fs.s3a.secret.key=$SECRET_KEY" \
  /app/scripts/leer_resumen.py 2>&1) || { echo "$SALIDA" >&2; exit 1; }

echo "Resumen ventas por categoría (leído con Spark):"
TABLA=$(grep -E '^[+|]' <<< "$SALIDA" || true)
if [ -z "$TABLA" ]; then
  echo "$SALIDA" >&2
  echo "No se encontró la tabla del resumen" >&2
  exit 1
fi
echo "$TABLA"
