#!/bin/bash
# Demuestra la compactación con OPTIMIZE. Las cargas pequeñas dejan muchos ficheros; OPTIMIZE los une.
# Para que haya algo que compactar, crea una tabla de demostración aparte (no toca silver) con tres
# cargas pequeñas, una por cada resto de liquidacion_id % 3, y muestra los ficheros activos antes y después.
set -e
cd "$(dirname "$0")"
. ./comprobar_lakehouse.sh

DEMO='delta.`s3a://lakehouse/warehouse/demo/liquidaciones_pequenas`'
SILVER='delta.`s3a://lakehouse/warehouse/silver/liquidaciones`'

spark_sql() {
  docker compose -p lakehouse_delta --profile jobs run --rm -T spark \
    /opt/spark/bin/spark-sql --master spark://spark-master:7077 -S "$@" 2> >(grep -v -E 'incubator|sun.security.action|SLF4J' >&2)
}

# numFiles de DESCRIBE DETAIL: es la décima columna de la fila de valores (empieza por "delta").
# spark-sql no imprime cabecera en este modo, por eso se usa la posición de la columna.
ficheros() {
  spark_sql -e "DESCRIBE DETAIL $DEMO;" | awk -F'\t' '/^delta\t/ {print $10}'
}

echo "Crear la tabla de demostración con tres cargas pequeñas"
spark_sql -e "CREATE OR REPLACE TABLE $DEMO USING delta AS SELECT * FROM $SILVER WHERE liquidacion_id % 3 = 0;" >/dev/null
spark_sql -e "INSERT INTO $DEMO SELECT * FROM $SILVER WHERE liquidacion_id % 3 = 1;" >/dev/null
spark_sql -e "INSERT INTO $DEMO SELECT * FROM $SILVER WHERE liquidacion_id % 3 = 2;" >/dev/null

ANTES=$(ficheros)
echo "Ficheros activos antes de OPTIMIZE: $ANTES"
spark_sql -e "OPTIMIZE $DEMO;" >/dev/null
DESPUES=$(ficheros)
echo "Ficheros activos después de OPTIMIZE: $DESPUES"
