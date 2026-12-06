#!/bin/bash
set -e
cd "$(dirname "$0")"
./aws.sh s3 mv s3://data-lake/raw/ventas/year=2026/ventas.csv \
      s3://data-lake/raw/ventas/year=2026/month=04/day=01/ventas.csv
