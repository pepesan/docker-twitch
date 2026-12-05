#!/bin/bash
# Prepara los directorios de datos de las fuentes
set -e
cd "$(dirname "$0")"
mkdir -p ./volumes/ventas ./volumes/logistica
echo "Listo. Siguiente paso: ./01_launch.sh"
