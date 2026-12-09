#!/bin/bash
# Solución del ejercicio de la unidad 3: compara silver.liquidaciones en el commit inicial
# con su versión actual (viaje en el tiempo con as.of.instant). Lo calcula scripts/solucion_hudi.py.
set -e
cd "$(dirname "$0")"
docker compose -p lakehouse_hudi --profile jobs run --rm -T spark \
  /opt/spark/bin/spark-submit --master spark://spark-master:7077 /app/scripts/solucion_hudi.py 2>/dev/null \
  | grep -E '^(Primer commit|Filas)'
