#!/bin/bash
# Elimina los contenedores del ejemplo (incluidos omp y ollama). Conserva la imagen local y los modelos.
# El workspace/ (copia editable de los proyectos) tampoco se borra.
set -e
cd "$(dirname "$0")"
docker compose --profile omp down --remove-orphans
echo "Contenedores del ejemplo 76 eliminados. La imagen local y los modelos se conservan."
