#!/bin/bash
# Espera a que el catálogo Nessie responda a la API Iceberg REST. Falla si no responde en 2 minutos.
# Requiere ./01_levantar_servicios.sh.
set -e
cd "$(dirname "$0")"

echo "==> Esperando al catálogo Nessie"
for _ in $(seq 1 60); do
  if docker run --rm --network hibrida_63_default alpine:3.21 \
       wget -q -O /dev/null "http://nessie:19120/iceberg/v1/config?warehouse=lab"; then
    echo "Nessie responde. Siguiente paso: ./04_generar_batch.sh (opcional antes: ./18_construir_spark.sh)"
    exit 0
  fi
  sleep 2
done

echo "ERROR: Nessie no responde tras 2 minutos. Revisa ./13_logs.sh nessie" >&2
exit 1
