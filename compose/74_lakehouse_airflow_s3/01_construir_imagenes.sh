#!/bin/bash
# Construye las imágenes que usa compose.yaml (Spark y Airflow) con docker compose build. No arranca nada.
# Es distinto de ./00b_construir_imagen.sh, que construye la imagen para publicarla en Docker Hub.
set -e
cd "$(dirname "$0")"

docker compose build
echo "Imágenes construidas. Siguiente paso: ./02_arrancar_garage.sh"
