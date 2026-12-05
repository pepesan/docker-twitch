#!/bin/bash
# Estado de las fuentes y de Trino
set -e
cd "$(dirname "$0")"
docker compose -p data_fabric ps
