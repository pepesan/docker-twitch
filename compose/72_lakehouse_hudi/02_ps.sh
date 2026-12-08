#!/bin/bash
# Muestra el timeline de Hudi (commits completados) de la tabla silver.liquidaciones
set -e
cd "$(dirname "$0")"
docker compose -p lakehouse_hudi --profile jobs run --rm spark sh -c \
  'ls /warehouse/silver/liquidaciones/.hoodie/timeline | grep -E "\.(commit|replacecommit|deltacommit)$" | sort'
