#!/usr/bin/env bash
# Sube el CSV de ventas al bucket "lago", en la misma ruta que en Garage:
# raw/ventas/year=2026/ventas.csv. Requiere que el bucket exista (21_crear_bucket.sh).
set -euo pipefail
cd "$(dirname "$0")"

BUCKET=lago
CSV=ficheros/ventas_dia_01.csv
DESTINO=raw/ventas/year=2026/ventas.csv

if [ ! -f "$CSV" ]; then
  echo "Falta $CSV" >&2
  exit 1
fi

./aws.sh s3 cp "$CSV" "s3://$BUCKET/$DESTINO"
