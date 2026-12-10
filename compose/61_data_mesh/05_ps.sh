#!/bin/bash
# Estado de los dominios
set -e
cd "$(dirname "$0")"
docker compose -p data_mesh ps
