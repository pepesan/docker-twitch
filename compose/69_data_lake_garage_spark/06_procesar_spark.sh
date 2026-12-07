#!/bin/bash
# Lanza un job de Spark en un contenedor efímero. El job se envía al master, el worker lo ejecuta,
# lee las ventas del bucket por S3A, agrega por categoría y escribe el resultado en Parquet.
set -e
cd "$(dirname "$0")"

FICHERO=volumes/garage/practica.env
if [ ! -f "$FICHERO" ]; then
  echo "Falta $FICHERO. Ejecuta antes ./04_crear_lago.sh" >&2
  exit 1
fi
# Carga KEY_ID y SECRET_KEY sin imprimirlos. Spark oculta en su UI las propiedades con "access.key" y "secret".
set -a; . "$FICHERO"; set +a

docker compose run --rm spark /opt/spark/bin/spark-submit \
  --master spark://spark-master:7077 \
  --conf "spark.hadoop.fs.s3a.access.key=$KEY_ID" \
  --conf "spark.hadoop.fs.s3a.secret.key=$SECRET_KEY" \
  /app/scripts/procesar_ventas.py
