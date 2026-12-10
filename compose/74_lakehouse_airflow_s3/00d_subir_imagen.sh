#!/bin/bash
# Sube a Docker Hub las dos imágenes locales con los nombres que usa compose.yaml.
# Requiere haberlas construido (./00c_construir_imagen.sh) y "docker login" con la cuenta de las imágenes.
set -e
cd "$(dirname "$0")"

for IMAGEN in pepesan/lakehouse-airflow-s3:3.4.0 pepesan/lakehouse-spark-s3:4.1.4; do
  docker image inspect "$IMAGEN" >/dev/null 2>&1 || { echo "No existe $IMAGEN en local. Ejecuta antes ./00c_construir_imagen.sh" >&2; exit 1; }
  docker push "$IMAGEN"
done
