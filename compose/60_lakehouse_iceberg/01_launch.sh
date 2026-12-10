#!/bin/bash
# Levanta el sistema: Garage, Garage UI (bucket lakehouse y claves) y el cluster Spark (master y worker).
# No genera datos ni construye tablas: eso lo hacen los pasos siguientes.
set -e
cd "$(dirname "$0")"

./00_init.sh

echo "==> Levantando Garage y Garage UI"
docker compose -p lakehouse_iceberg up -d garage garage-ui
echo -n "Esperando a Garage"
for i in $(seq 1 30); do
  if docker compose -p lakehouse_iceberg exec -T garage /garage -c /etc/garage.toml status >/dev/null 2>&1; then
    echo " ... listo"
    break
  fi
  echo -n "."
  sleep 2
done

echo "==> Creando el bucket lakehouse y las claves de acceso"
./02_crear_lago.sh

echo "==> Levantando el cluster Spark standalone (master y worker)"
docker compose -p lakehouse_iceberg up -d spark-master spark-worker

echo
echo "Sistema levantado:"
echo "  Garage UI (bucket lakehouse): http://localhost:8090"
echo "  UI del master Spark:          http://localhost:8080"
echo
echo "Siguientes pasos:"
echo "  ./03_generar_datos.sh      genera los CSV de origen en ./volumes/raw"
echo "  ./04_cargar_bronze.sh      carga la capa bronze (tarea Spark)"
echo "  ./05_ver_bronze.sh         muestra el contenido de la capa bronze"
echo "  ./06_cargar_silver.sh      carga la capa silver: tipos, esquema, MERGE y viaje en el tiempo"
echo "  ./07_ver_silver.sh         muestra el contenido de la capa silver"
echo "  ./08_cargar_gold.sh        carga la capa gold: recaudación mensual"
echo "  ./09_ver_gold.sh           muestra el contenido de la capa gold"
