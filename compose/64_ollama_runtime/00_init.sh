#!/bin/bash
# Prepara el almacenamiento de modelos dentro del ejemplo: ./models, que es el que monta compose.yaml.
# Así el ejemplo se ejecuta desde su propio directorio, sin rutas externas.
set -e
cd "$(dirname "$0")"

mkdir -p ./models
if [ ! -w ./models ]; then
  echo "ERROR: ./models no es escribible por este usuario." >&2
  exit 1
fi
echo "Modelos en: $(pwd)/models"
echo "Siguiente paso: ./01_arrancar.sh"
