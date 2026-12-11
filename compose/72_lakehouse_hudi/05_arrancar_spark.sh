#!/bin/bash
# Levanta el cluster Spark standalone: master y worker. No ejecuta ningún trabajo.
# Requiere ./03_crear_claves.sh (la clave practica que usan los ejecutores).
set -e
cd "$(dirname "$0")"

if [ ! -f volumes/garage/practica.env ]; then
  echo "Falta volumes/garage/practica.env. Ejecute antes ./03_crear_claves.sh" >&2
  exit 1
fi

docker compose -p lakehouse_hudi up -d spark-master spark-worker

echo "Cluster Spark levantado."
echo "  UI del master Spark: http://localhost:8180"
echo "  UI del worker:       http://localhost:8181"
echo "Siguiente paso: ./06_generar_datos.sh"
