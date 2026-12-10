#!/bin/bash
# Levanta el cluster Spark standalone: master y worker. No ejecuta ningún trabajo.
# Requiere ./02_crear_lago.sh (la clave practica que usan los ejecutores).
set -e
cd "$(dirname "$0")"

if [ ! -f volumes/garage/practica.env ]; then
  echo "Falta volumes/garage/practica.env. Ejecute antes ./02_crear_lago.sh" >&2
  exit 1
fi

docker compose -p lakehouse_delta up -d spark-master spark-worker

echo "Cluster Spark levantado."
echo "  UI del master Spark: http://localhost:8090"
echo "  UI del worker:       http://localhost:8091"
echo "Siguiente paso: ./04_generar_datos.sh"
