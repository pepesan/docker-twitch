#!/bin/bash
# Sube los CSV de ficheros/ a la zona de origen del lago: s3://data-lake/ventas/
set -e
cd "$(dirname "$0")"

for f in ficheros/*.csv; do
  ./aws.sh s3 cp "$f" "s3://data-lake/ventas/$(basename "$f")"
done
./aws.sh s3 ls s3://data-lake/ventas/
