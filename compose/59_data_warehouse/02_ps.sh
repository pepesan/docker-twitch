#!/bin/bash
# Muestra el estado de los contenedores del entorno
set -e
cd "$(dirname "$0")"
docker compose -p data_warehouse ps
