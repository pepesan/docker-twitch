#!/bin/bash
# Levanta el sistema: Garage (con el bucket lakehouse y sus claves) y el cluster Spark (master y worker).
# No genera datos ni carga tablas: eso lo hacen los pasos siguientes (04 a 07), uno por responsabilidad.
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

echo
echo "Sistema levantado:"
echo "  Garage UI (bucket lakehouse): http://localhost:8092"
echo "  UI del master Spark:          http://localhost:8090"
echo
echo "Siguientes pasos:"
echo "  ./04_generar_datos.sh      genera los CSV de origen en ./volumes/raw"
echo "  ./05_cargar_bronze.sh      carga la capa bronze (tarea Spark)"
echo "  ./06_cargar_silver.sh      carga la capa silver: tipos, esquema, MERGE y viaje en el tiempo"
echo "  ./07_cargar_gold.sh        carga la capa gold: recaudación mensual"
