#!/bin/bash
# Muestra el registro de transacciones de silver.liquidaciones (_delta_log) y las acciones de una versión:
#   add    = fichero Parquet que entra en la tabla en esa versión
#   remove = fichero Parquet que sale de la tabla (lo sustituye una versión posterior)
# Uso: ./13_registro_delta.sh [versión]    (sin argumento, la última versión)
set -e
cd "$(dirname "$0")"
. ./comprobar_lakehouse.sh

TABLA=warehouse/silver/liquidaciones

echo "== Ficheros del registro (_delta_log)"
./aws.sh s3 ls "s3://lakehouse/$TABLA/_delta_log/"

if [ -n "$1" ]; then
  VERSION=$((10#$1))
else
  ULTIMO=$(./aws.sh s3 ls "s3://lakehouse/$TABLA/_delta_log/" | grep -oE '[0-9]{20}\.json' | sort | tail -n 1)
  VERSION=$((10#${ULTIMO%.json}))
fi
NUM=$(printf '%020d' "$VERSION")

echo
echo "== Acciones de la versión $VERSION (add = entra, remove = sale)"
./aws.sh s3 cp "s3://lakehouse/$TABLA/_delta_log/$NUM.json" - \
  | grep -oE '"(add|remove)":\{"path":"[^"]*"' \
  | sed -E 's/^"(add|remove)":\{"path":"/\1  /; s/"$//' \
  | cut -c1-160
