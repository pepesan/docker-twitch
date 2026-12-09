#!/bin/bash
# Levanta Garage (bucket lakehouse y claves) y el cluster Spark, genera los datos de origen y construye
# el lakehouse (bronze, silver y gold) con cargas, MERGE y viajes en el tiempo.
# Las tablas Delta se escriben en el bucket lakehouse de Garage (s3a://lakehouse/warehouse).
set -e
cd "$(dirname "$0")"

./00_init.sh

echo "==> Levantando Garage y Garage UI"
docker compose -p lakehouse_delta up -d garage garage-ui
echo -n "Esperando a Garage"
for i in $(seq 1 30); do
  if docker compose -p lakehouse_delta exec -T garage /garage -c /etc/garage.toml status >/dev/null 2>&1; then
    echo " ... listo"
    break
  fi
  echo -n "."
  sleep 2
done

echo "==> Creando el bucket lakehouse y las claves de acceso"
./08_crear_lago.sh

echo "==> Levantando el cluster Spark standalone (master y worker)"
docker compose -p lakehouse_delta up -d spark-master spark-worker

echo "==> Generando ficheros de origen en ./volumes/raw"
docker compose -p lakehouse_delta --profile jobs run --rm spark \
  python3 scripts/generar_datos.py

echo "==> Construyendo el lakehouse con Spark"
docker compose -p lakehouse_delta --profile jobs run --rm spark \
  /opt/spark/bin/spark-submit --master spark://spark-master:7077 /app/scripts/lakehouse_delta.py

echo
echo "UI del master Spark (aplicaciones en marcha): http://localhost:8090"
echo "Garage UI (bucket lakehouse): http://localhost:8092"
echo "Lakehouse listo en s3://lakehouse/warehouse"
echo "Consultas: ./05_consultas.sh"
