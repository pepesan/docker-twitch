#!/bin/bash
# Construye la imagen de Spark + Iceberg, genera los datos de origen y construye
# el lakehouse (bronze, silver y gold) con cargas, MERGE y viajes en el tiempo.
set -e
cd "$(dirname "$0")"

./00_init.sh

echo "==> Levantando el cluster Spark standalone (master y worker)"
docker compose -p lakehouse_iceberg up -d --build spark-master spark-worker

echo "==> Generando ficheros de origen en ./volumes/raw"
docker compose -p lakehouse_iceberg --profile jobs run --rm --build spark \
  python3 scripts/generar_datos.py

echo "==> Construyendo el lakehouse con Spark"
docker compose -p lakehouse_iceberg --profile jobs run --rm spark \
  /opt/spark/bin/spark-submit --master spark://spark-master:7077 /app/scripts/lakehouse_iceberg.py

echo
echo "UI del master Spark (aplicaciones en marcha): http://localhost:8080"
echo "Lakehouse listo en ./volumes/warehouse"
echo "Consultas: ./05_consultas.sh"
