#!/bin/bash
# Estado de los contenedores de la malla: servicio, estado y puertos publicados
set -e
cd "$(dirname "$0")"
docker compose -p data_mesh ps --format 'table {{.Service}}\t{{.Status}}\t{{.Ports}}'
