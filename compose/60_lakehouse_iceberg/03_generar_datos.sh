#!/bin/bash
# Genera los ficheros de origen en ./volumes/raw: maestro de contribuyentes, liquidaciones del día 1 y del día 2.
# Requiere el sistema levantado (./01_launch.sh).
set -e
cd "$(dirname "$0")"
. ./comprobar_lakehouse.sh

docker compose -p lakehouse_iceberg --profile jobs run --rm spark \
  python3 scripts/generar_datos.py
