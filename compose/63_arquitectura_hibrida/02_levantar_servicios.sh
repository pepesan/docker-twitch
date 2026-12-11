#!/bin/bash
# Levanta los servicios de la arquitectura: Garage (lago), Kafka y PostgreSQL (DW) y, después, Nessie (catálogo).
# Requiere ./00_init.sh, que crea ./volumes y la configuración de Garage.
set -e
cd "$(dirname "$0")"

[ -f volumes/garage/garage.toml ] || { echo "Falta volumes/garage/garage.toml. Ejecuta antes ./00_init.sh" >&2; exit 1; }

echo "==> Levantando Garage, Kafka y el DW (PostgreSQL)"
docker compose -p hibrida_63 up -d --wait garage kafka dw_postgres
docker compose -p hibrida_63 up -d garage-ui kafka-ui

echo "==> Levantando Nessie (catálogo Iceberg)"
docker compose -p hibrida_63 up -d nessie

echo "Servicios levantados. Siguiente paso: ./03_preparar_garage.sh"
