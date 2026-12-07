#!/bin/bash
# Arranca el lago (Garage), el catálogo (Nessie), Kafka y el DW (PostgreSQL),
# prepara el bucket, construye la imagen de Spark y ejecuta el flujo completo.
set -e
cd "$(dirname "$0")"

./00_init.sh

echo "==> Levantando servicios"
docker compose -p hibrida_63 up -d --wait garage kafka dw_postgres
docker compose -p hibrida_63 up -d nessie

echo "==> Preparando Garage"
scripts/garage_setup.sh

echo "==> Esperando al catálogo Nessie"
for _ in $(seq 1 60); do
  docker run --rm --network hibrida_63_default alpine:3.21 wget -q -O /dev/null "http://nessie:19120/iceberg/v1/config?warehouse=lab" && break
  sleep 2
done

echo "==> Construyendo la imagen de Spark"
docker compose -p hibrida_63 --profile jobs build spark

./04_generar_batch.sh
./05_productor_kafka.sh 0 200
./06_consumir_kafka.sh
./07_lakehouse_hibrido.sh
./08_cargar_dw.sh
./09_consultas.sh

echo
echo "Arquitectura híbrida lista. Consultas: ./09_consultas.sh"
