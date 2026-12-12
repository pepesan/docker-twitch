#!/bin/bash
# Declara en DataHub el linaje del producto de consumo: dp_liquidaciones (tributos) y dp_expedientes (urbanismo)
# alimentan resolucion_por_distrito.csv del bucket plataforma. Requiere la ingesta (./08_ingestar_catalogo.sh).
set -e
cd "$(dirname "$0")"
docker compose -p datahub_catalogo --env-file volumes/datahub.env --profile jobs run --rm --no-deps \
  --entrypoint python ingesta -W ignore /app/scripts/linaje.py emitir
echo "Linaje emitido. Siguiente paso: ./12_consultar_catalogo.sh"
