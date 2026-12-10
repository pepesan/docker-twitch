#!/bin/bash
# Genera los ficheros de origen en ./volumes/raw: maestro de contribuyentes, liquidaciones del día 1 y del día 2.
# Requiere el sistema levantado (./01_arrancar_garage.sh, ./02_crear_lago.sh y ./03_arrancar_spark.sh).
set -e
cd "$(dirname "$0")"
docker compose -p lakehouse_hudi --profile jobs run --rm spark python3 scripts/generar_datos.py
