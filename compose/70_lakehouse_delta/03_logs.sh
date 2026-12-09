#!/bin/bash
# Muestra los ficheros del warehouse en el bucket lakehouse de Garage (metadatos y datos Parquet de cada tabla)
set -e
cd "$(dirname "$0")"
./aws.sh s3 ls s3://lakehouse/warehouse/ --recursive
