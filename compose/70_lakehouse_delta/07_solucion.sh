#!/bin/bash
# Solución del ejercicio de la unidad 3: compara la tabla silver.liquidaciones en su versión 0
# (carga inicial) con su versión actual (viaje en el tiempo con VERSION AS OF).
set -e
cd "$(dirname "$0")"

spark_sql() {
  docker compose -p lakehouse_delta --profile jobs run --rm -T spark \
    /opt/spark/bin/spark-sql --master spark://spark-master:7077 -S "$@"
}

RUTA='delta.`s3a://lakehouse/warehouse/silver/liquidaciones`'
ACTUALES=$(spark_sql -e "SELECT COUNT(*) FROM $RUTA;" | tail -n 1)
VERSION_0=$(spark_sql -e "SELECT COUNT(*) FROM $RUTA VERSION AS OF 0;" | tail -n 1)
if [ -z "$ACTUALES" ]; then
  echo "No hay datos en $RUTA. Ejecute antes ./01_launch.sh" >&2
  exit 1
fi
echo "Filas actuales: $ACTUALES"
echo "Filas en la primera versión: $VERSION_0"
