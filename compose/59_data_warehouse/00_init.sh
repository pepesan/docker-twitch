#!/bin/bash
# Prepara los directorios de datos de los contenedores (volumes/) antes del primer arranque.
set -e
cd "$(dirname "$0")"

mkdir -p ./volumes/mysql ./volumes/postgres

echo "Listo. Directorios de datos en ./volumes/ (mysql, postgres)."
echo "Siguiente paso: ./01_launch.sh"
