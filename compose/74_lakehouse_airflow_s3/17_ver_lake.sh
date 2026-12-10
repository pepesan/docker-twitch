#!/bin/bash
# Lista los objetos del lago y compara recuentos del origen y de cada capa.
# Uso: ./17_ver_lake.sh [AAAA-MM-DD]
cd "$(dirname "$0")"
FECHA=${1:-2026-04-01}
echo "==> Objetos en s3://lakehouse"
./aws.sh s3 ls s3://lakehouse/ --recursive --human-readable | tail -n 20
echo "==> Recuentos para $FECHA"
docker compose exec -T airflow-scheduler /opt/spark/bin/spark-submit --master spark://spark-master:7077 \
  --conf spark.driver.host=airflow-scheduler --conf spark.driver.bindAddress=0.0.0.0 \
  --conf spark.hadoop.fs.s3a.access.key="$(. volumes/garage/s3.env; echo "$KEY_ID")" \
  --conf spark.hadoop.fs.s3a.secret.key="$(. volumes/garage/s3.env; echo "$SECRET_KEY")" \
  /opt/airflow/jobs/consultar.py "$FECHA" 2>/dev/null | grep RESUMEN
