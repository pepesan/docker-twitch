#!/bin/bash
# Muestra el linaje que DataHub guarda del producto de consumo: de qué datasets depende y qué datasets dependen de los orígenes.
set -e
cd "$(dirname "$0")"
docker compose -p datahub_catalogo --env-file volumes/datahub.env --profile jobs run --rm --no-deps \
  --entrypoint python ingesta -W ignore /app/scripts/linaje.py ver
