#!/bin/bash
# Muestra la capa silver de una fecha: recuento de filas, esquema y primeras filas (las tablas Iceberg no se ven en Garage UI).
# Uso: ./17_ver_silver.sh [AAAA-MM-DD]
cd "$(dirname "$0")"
FECHA=${1:-2026-04-01}
docker compose exec -T airflow-scheduler /opt/spark/bin/spark-submit --master spark://spark-master:7077 \
  --conf spark.driver.host=airflow-scheduler --conf spark.driver.bindAddress=0.0.0.0 \
  --conf spark.hadoop.fs.s3a.access.key="$(. volumes/garage/s3.env; echo "$KEY_ID")" \
  --conf spark.hadoop.fs.s3a.secret.key="$(. volumes/garage/s3.env; echo "$SECRET_KEY")" \
  /opt/airflow/jobs/ver_capa.py silver "$FECHA" 2>/dev/null
