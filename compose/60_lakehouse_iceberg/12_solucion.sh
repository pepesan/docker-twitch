#!/bin/bash
# Solución del ejercicio de la unidad 3: localiza la primera instantánea de silver.liquidaciones
# y compara sus filas con las actuales (viaje en el tiempo con VERSION AS OF).
# Usa el snapshot_id de cada ejecución: no se fija a mano porque cambia en cada arranque.
set -e
cd "$(dirname "$0")"
. ./comprobar_lakehouse.sh

spark_sql() {
  docker compose -p lakehouse_iceberg --profile jobs run --rm -T spark \
    /opt/spark/bin/spark-sql --master spark://spark-master:7077 -S "$@"
}

PRIMERA=$(spark_sql -e "SELECT snapshot_id FROM lh.silver.liquidaciones.snapshots ORDER BY committed_at LIMIT 1;" | tail -n 1)
if [ -z "$PRIMERA" ]; then
  echo "No hay instantáneas en lh.silver.liquidaciones. Ejecute antes ./06_cargar_silver.sh" >&2
  exit 1
fi
echo "Primera instantánea: $PRIMERA"

ACTUALES=$(spark_sql -e "SELECT COUNT(*) FROM lh.silver.liquidaciones;" | tail -n 1)
PRIMERA_VERSION=$(spark_sql -e "SELECT COUNT(*) FROM lh.silver.liquidaciones VERSION AS OF $PRIMERA;" | tail -n 1)
echo "Filas actuales: $ACTUALES"
echo "Filas en la primera versión: $PRIMERA_VERSION"
