#!/bin/bash
# Construye en local la imagen del proceso ETL con el nombre que usa compose.yaml
# (pepesan/data-warehouse-etl:0.1). Opcional: sin ejecutarlo, Compose descarga la imagen de Docker Hub.
# Para reconstruirla después de cambiar Dockerfile.etl: ./00b_construir_imagen.sh
set -e
cd "$(dirname "$0")"

IMAGEN=pepesan/data-warehouse-etl:0.1
docker build -t "$IMAGEN" -f Dockerfile.etl .
echo "Imagen lista: $IMAGEN"
