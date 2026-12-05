#!/bin/bash
# Prepara los directorios de datos (volumes/) antes del primer arranque
set -e
cd "$(dirname "$0")"
mkdir -p ./volumes/warehouse ./volumes/raw
echo "Listo. Directorios en ./volumes/ (raw, warehouse). Siguiente paso: ./01_launch.sh"
