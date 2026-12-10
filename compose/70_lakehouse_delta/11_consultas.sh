#!/bin/bash
# Consultas sobre las tablas Delta (por ruta): gold, historial de silver y esquema actual.
# Cada consulta va precedida de un título. Del historial solo se muestran versión, fecha y operación.
set -e
cd "$(dirname "$0")"
. ./comprobar_lakehouse.sh

GOLD='delta.`s3a://lakehouse/warehouse/gold/recaudacion_mensual`'
SILVER='delta.`s3a://lakehouse/warehouse/silver/liquidaciones`'

spark_sql() {
  docker compose -p lakehouse_delta --profile jobs run --rm -T spark \
    /opt/spark/bin/spark-sql --master spark://spark-master:7077 -S --hiveconf hive.cli.print.header=true -e "$1" \
    2> >(grep -v -E 'incubator|sun.security.action|SLF4J|^Time taken' >&2)
}

echo "== 1. Recaudación mensual (capa gold): primeras 20 filas"
spark_sql "SELECT mes, distrito, canal_pago, liquidaciones, importe_total FROM $GOLD ORDER BY mes, distrito, canal_pago LIMIT 20;"
echo
echo "== 2. Historial de silver.liquidaciones: un commit por versión"
spark_sql "DESCRIBE HISTORY $SILVER;" | awk -F'\t' '{print $1 "\t" $2 "\t" $5}'
echo
echo "== 3. Esquema actual de silver.liquidaciones (canal_pago se añadió en la versión 1)"
spark_sql "DESCRIBE TABLE $SILVER;"
