#!/bin/bash
# Prepara Garage: layout de un nodo, clave de laboratorio y bucket del lago (scripts/garage_setup.sh).
# Requiere ./02_levantar_servicios.sh (Garage en marcha). Es idempotente.
set -e
cd "$(dirname "$0")"

echo "==> Preparando Garage"
scripts/garage_setup.sh

echo "Garage preparado. Siguiente paso: ./04_esperar_nessie.sh"
