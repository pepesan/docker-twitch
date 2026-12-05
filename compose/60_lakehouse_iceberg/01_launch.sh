#!/bin/bash
# Construye la imagen de Spark + Iceberg, genera los datos de origen y construye
# el lakehouse (bronze, silver y gold) con cargas, MERGE y viajes en el tiempo.
set -e
cd "$(dirname "$0")"

./00_init.sh

echo "==> Generando ficheros de origen en ./volumes/raw"
docker compose -p lakehouse_iceberg --profile jobs run --rm --build spark \
  python3 scripts/generar_datos.py

echo "==> Construyendo el lakehouse con Spark"
docker compose -p lakehouse_iceberg --profile jobs run --rm spark \
  /opt/spark/bin/spark-submit /app/scripts/lakehouse_iceberg.py

echo
echo "Lakehouse listo en ./volumes/warehouse"
echo "Consultas: ./05_consultas.sh"
