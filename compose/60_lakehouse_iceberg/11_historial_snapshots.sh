#!/bin/bash
# Muestra el historial de instantáneas de silver.liquidaciones (una por escritura) con spark-sql.
# Muestra una fila por escritura, de la primera a la última, con cabecera de columnas.
# Copie el snapshot_id de la primera fila: se usa en VERSION AS OF (ver 12_solucion.sh).
set -e
cd "$(dirname "$0")"
. ./comprobar_lakehouse.sh

docker compose -p lakehouse_iceberg --profile jobs run --rm spark \
  /opt/spark/bin/spark-sql --master spark://spark-master:7077 -S --hiveconf hive.cli.print.header=true -e \
  "SELECT snapshot_id, committed_at, operation FROM lh.silver.liquidaciones.snapshots ORDER BY committed_at;" \
  2> >(grep -v -E 'incubator|sun.security.action|SLF4J|^Time taken|^ Container ' >&2)
