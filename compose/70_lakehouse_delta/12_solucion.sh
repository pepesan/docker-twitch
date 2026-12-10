#!/bin/bash
# Solución del ejercicio de la unidad 3: compara la tabla silver.liquidaciones en su versión 0
# (carga inicial) con su versión actual (viaje en el tiempo con VERSION AS OF).
# Las consultas están en scripts/solucion_viaje.sql.
set -e
cd "$(dirname "$0")"
. ./comprobar_lakehouse.sh

docker compose -p lakehouse_delta --profile jobs run --rm -T spark \
  /opt/spark/bin/spark-sql --master spark://spark-master:7077 -S -f /app/scripts/solucion_viaje.sql \
  2> >(grep -v -E 'incubator|sun.security.action|SLF4J|^Time taken|^ Container ' >&2) | grep -E '^Filas'
