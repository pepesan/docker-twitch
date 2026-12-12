#!/bin/bash
# Estado de los contenedores de la malla y del catálogo: servicio, estado y puertos publicados
set -e
cd "$(dirname "$0")"
docker compose -p datahub_catalogo --env-file volumes/datahub.env ps --format 'table {{.Service}}\t{{.Status}}\t{{.Ports}}'
