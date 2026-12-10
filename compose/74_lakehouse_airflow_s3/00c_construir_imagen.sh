#!/bin/bash
# Único script que construye las imágenes propias del ejemplo, con los nombres que usa compose.yaml:
#   pepesan/lakehouse-airflow-s3:3.4.0  (Airflow con Spark y S3, Dockerfile.airflow)
#   pepesan/lakehouse-spark-s3:4.1.4    (Spark standalone con S3, Dockerfile.spark)
# Opcional: sin ejecutarlo, Compose descarga las imágenes de Docker Hub.
set -e
cd "$(dirname "$0")"

docker build -t pepesan/lakehouse-airflow-s3:3.4.0 -f Dockerfile.airflow .
docker build -t pepesan/lakehouse-spark-s3:4.1.4 -f Dockerfile.spark .
echo "Imágenes listas: pepesan/lakehouse-airflow-s3:3.4.0 y pepesan/lakehouse-spark-s3:4.1.4"
