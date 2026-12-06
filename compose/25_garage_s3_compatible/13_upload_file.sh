#!/bin/bash
set -e
cd "$(dirname "$0")"
./aws.sh s3 cp ficheros/ventas_dia_01.csv s3://data-lake/raw/ventas/year=2026/ventas.csv
