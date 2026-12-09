#!/bin/bash
# Muestra el timeline de Hudi (commits completados) de la tabla silver.liquidaciones, leído de Garage
set -e
cd "$(dirname "$0")"
./aws.sh s3 ls s3://lakehouse/warehouse/silver/liquidaciones/.hoodie/timeline/ \
  | awk '{print $4}' | grep -E '\.(commit|replacecommit|deltacommit)$' | sort
