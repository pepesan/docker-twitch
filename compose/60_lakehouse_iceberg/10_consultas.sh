#!/bin/bash
# Consultas sobre las tablas Iceberg (catálogo lh): gold, historial de silver, ficheros y esquema actual.
# Cada consulta va precedida de un título. Los ficheros se muestran sin su ruta completa.
set -e
cd "$(dirname "$0")"
. ./comprobar_lakehouse.sh

spark_sql() {
  docker compose -p lakehouse_iceberg --profile jobs run --rm -T spark \
    /opt/spark/bin/spark-sql --master spark://spark-master:7077 -S --hiveconf hive.cli.print.header=true -e "$1" \
    2> >(grep -v -E 'incubator|sun.security.action|SLF4J|^Time taken|^ Container ' >&2)
}

echo "== 1. Recaudación mensual (capa gold): primeras 20 filas"
spark_sql "SELECT mes, distrito, canal_pago, liquidaciones, importe_total FROM lh.gold.recaudacion_mensual ORDER BY mes, distrito, canal_pago LIMIT 20;"
echo
echo "== 2. Historial de silver.liquidaciones: una instantánea por escritura"
spark_sql "SELECT committed_at, snapshot_id, operation FROM lh.silver.liquidaciones.snapshots ORDER BY committed_at;"
echo
echo "== 3. Ficheros que componen silver.liquidaciones: filas y tamaño de cada uno"
spark_sql "SELECT record_count, file_size_in_bytes FROM lh.silver.liquidaciones.files;"
echo
echo "== 4. Esquema actual de silver.liquidaciones (canal_pago se añadió tras la carga inicial)"
spark_sql "DESCRIBE TABLE lh.silver.liquidaciones;"
