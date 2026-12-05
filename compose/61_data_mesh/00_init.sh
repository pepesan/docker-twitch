#!/bin/bash
# Prepara los directorios de datos de cada dominio y de la salida de la plataforma
set -e
cd "$(dirname "$0")"
mkdir -p ./volumes/ventas ./volumes/logistica ./volumes/salida
echo "Listo. Siguiente paso: ./01_launch.sh"
