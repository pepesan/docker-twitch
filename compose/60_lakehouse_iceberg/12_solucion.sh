#!/bin/bash
# Solución del ejercicio de la unidad 3: localiza la primera instantánea de silver.liquidaciones
# y compara sus filas con las actuales (viaje en el tiempo con VERSION AS OF).
# Las consultas están en scripts/solucion_viaje.sql. El snapshot_id cambia en cada arranque: se lee del historial.
set -e
cd "$(dirname "$0")"
. ./comprobar_lakehouse.sh

spark_sql() {
  docker compose -p lakehouse_iceberg --profile jobs run --rm -T spark \
    /opt/spark/bin/spark-sql --master spark://spark-master:7077 -S "$@" \
    2> >(grep -v -E 'incubator|sun.security.action|SLF4J|^Time taken|^ Container ' >&2)
}

PRIMERA=$(spark_sql -e "SELECT snapshot_id FROM lh.silver.liquidaciones.snapshots ORDER BY committed_at LIMIT 1;" | tail -n 1)
if [ -z "$PRIMERA" ]; then
  echo "No hay instantáneas en lh.silver.liquidaciones. Ejecute antes ./06_cargar_silver.sh" >&2
  exit 1
fi
echo "Primera instantánea: $PRIMERA"
spark_sql --hivevar primera="$PRIMERA" -f /app/scripts/solucion_viaje.sql | grep -E '^Filas'
