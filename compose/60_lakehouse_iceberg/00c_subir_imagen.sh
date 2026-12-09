#!/bin/bash
# Sube a Docker Hub la imagen local con el nombre que usa compose.yaml (pepesan/lakehouse-iceberg-spark:4.1.4).
# Requiere haber construido la imagen (./00b_construir_imagen.sh) y "docker login" con la cuenta de la imagen.
set -e
cd "$(dirname "$0")"

IMAGEN=pepesan/lakehouse-iceberg-spark:4.1.4
docker image inspect "$IMAGEN" >/dev/null 2>&1 || { echo "No existe $IMAGEN en local. Ejecuta antes ./00b_construir_imagen.sh" >&2; exit 1; }
docker push "$IMAGEN"
