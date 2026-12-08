#!/bin/bash
# Estado de los contenedores del catálogo
set -e
cd "$(dirname "$0")"
docker compose -p datahub_catalogo --env-file volumes/datahub.env ps
