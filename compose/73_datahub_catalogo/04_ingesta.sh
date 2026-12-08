#!/bin/bash
# Repite la ingesta de metadatos. Es idempotente: DataHub actualiza las entidades, no las duplica.
set -e
cd "$(dirname "$0")"
docker compose -p datahub_catalogo --env-file volumes/datahub.env --profile jobs run --rm --build ingesta
