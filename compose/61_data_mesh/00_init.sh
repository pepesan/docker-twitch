#!/bin/bash
# Prepara los directorios de datos de cada dominio y de la salida de la plataforma
set -e
cd "$(dirname "$0")"
mkdir -p ./volumes/tributos ./volumes/urbanismo ./volumes/salida
echo "Listo. Siguiente paso: ./01_launch.sh"
